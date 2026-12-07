pragma Singleton
import QtQuick
import Quickshell
import org.kde.notificationmanager as Notifications
import org.kde.taskmanager as TaskManager

Singleton {
    id: service

    property TaskService taskService
    property QtObject activeCenter
    signal centerOpening()
    readonly property SystemClock clock: SystemClock { precision: SystemClock.Minutes }
    readonly property bool centerOpen: !!activeCenter
    readonly property bool dnd: quiet || settings.notificationsInhibitedByApplication
        || (settings.inhibitNotificationsWhenFullscreen && settings.fullscreenFocused)
        || (settings.inhibitNotificationsWhenScreensMirrored && settings.screensMirrored)
    readonly property bool inhibited: dnd || centerOpen
    readonly property var bannerIds: selection.ids
    readonly property bool overlayBanners: selection.overlay
    readonly property var replyDrafts: new Map()
    readonly property var soundHandled: new Set()
    property int senderRevision: 0
    readonly property ShellScreen centerScreen: activeCenter?.targetScreen ?? null
    readonly property alias quiet: inhibition.quiet

    readonly property Notifications.Settings settings: Notifications.Settings {
        onSettingsChanged: {
            service.refreshInhibition()
            Qt.callLater(service.updateBanners)
        }
    }
    readonly property Notifications.Notifications history: Notifications.Notifications {
        showNotifications: true
        showJobs: false
        showExpired: true
        showDismissed: false
        showAddedDuringInhibition: true
        ignoreBlacklistDuringInhibition: false
        groupMode: Notifications.Notifications.GroupApplicationsFlat
        groupLimit: 1
        expandUnread: false
        sortMode: Notifications.Notifications.SortByDate
        sortOrder: Qt.DescendingOrder
        blacklistedDesktopEntries: service.settings.historyBlacklistedApplications
        blacklistedNotifyRcNames: service.settings.historyBlacklistedServices
    }
    readonly property Notifications.Notifications popups: Notifications.Notifications {
        showNotifications: true
        showJobs: false
        blacklistedDesktopEntries: service.settings.popupBlacklistedApplications
        blacklistedNotifyRcNames: service.settings.popupBlacklistedServices

        sortMode: Notifications.Notifications.SortByTypeAndUrgency
        sortOrder: Qt.AscendingOrder
        showAddedDuringInhibition: true
        ignoreBlacklistDuringInhibition: false

        onRowsInserted: Qt.callLater(service.updateBanners)
        onRowsRemoved: Qt.callLater(service.updateBanners)
        onRowsMoved: Qt.callLater(service.updateBanners)
        onModelReset: Qt.callLater(service.updateBanners)
        onLayoutChanged: Qt.callLater(service.updateBanners)
        onDataChanged: Qt.callLater(service.updateBanners)
    }

    QtObject {
        id: inhibition
        property bool quiet: false
    }

    QtObject {
        id: selection
        property var ids: []
        property bool overlay: false
    }

    Timer {
        id: deadline
        onTriggered: service.refreshInhibition()
    }

    Connections {
        target: SystemState
        function onWallClockChanged() { service.refreshInhibition() }
    }

    Connections {
        target: Notifications.Server
        function onValidChanged() { service.syncServer() }
        function onNotificationRemoved(id) {
            service.soundHandled.delete(id)
            service.replyDrafts.delete(id)
        }
    }
    Connections {
        target: service.taskService?.tasks ?? null
        function onRowsInserted() { service.senderRevision++ }
        function onRowsRemoved() { service.senderRevision++ }
        function onRowsMoved() { service.senderRevision++ }
        function onLayoutChanged() { service.senderRevision++ }
        function onModelReset() { service.senderRevision++ }
        function onDataChanged(first, last, changedRoles) {
            const roles = TaskManager.AbstractTasksModel
            if (!changedRoles.length || changedRoles.some(role => role === roles.AppId || role === roles.WinIdList
                    || role === roles.IsWindow || role === roles.IsGroupParent))
                service.senderRevision++
        }
    }

    Component.onCompleted: {
        refreshInhibition()
        syncServer()
        updateBanners()
    }
    onInhibitedChanged: syncServer()
    onDndChanged: {
        // Sweep suppressed rows while the previous policy is still known, so
        // allowed critical notifications remain queued when DND ends.
        updateBanners(!dnd)
    }
    onCenterOpenChanged: updateBanners(false, !centerOpen)

    function openCenter(center): void {
        centerOpening()
        activeCenter = center
    }

    // KDE keeps expired notifications in its cache. Mark expired transient rows
    // dismissed so the history filters them before grouping, without a second close.
    Notifications.Notifications {
        id: transientNotifications
        showNotifications: true
        showJobs: false
        showExpired: true
        showDismissed: false
        filterRole: Notifications.Notifications.TransientRole
        filterRegularExpression: /^true$/
        onRowsInserted: Qt.callLater(service.hideExpiredTransient)
        onDataChanged: (first, last, roles) => {
            if (roles.length === 0 || roles.includes(Notifications.Notifications.ExpiredRole))
                Qt.callLater(service.hideExpiredTransient)
        }
    }

    function refreshInhibition() {
        if (!settings || !inhibition)
            return

        const remaining = (settings.notificationsInhibitedUntil?.getTime() ?? 0) - Date.now()
        const manual = remaining > 0
        deadline.stop()
        if (manual) {
            deadline.interval = Math.min(Math.ceil(remaining), 2147483647)
            deadline.start()
        }
        inhibition.quiet = manual
    }

    function syncServer(): void {
        if (Notifications.Server.valid)
            Notifications.Server.inhibited = inhibited
    }

    function bannerAllowed(index, urgency, inDnd): bool {
        const roles = Notifications.Notifications
        if (popups.data(index, roles.UserActionFeedbackRole)) return true
        if (!inDnd) return urgency !== roles.LowUrgency || settings.lowPriorityPopups
        return (urgency === roles.CriticalUrgency && settings.criticalPopupsInDoNotDisturbMode)
            || settings.doNotDisturbPopupWhitelistedApplications.includes(popups.data(index, roles.DesktopEntryRole)
                || (popups.data(index, roles.ConfigurableRole) ? "" : "@other"))
            || settings.doNotDisturbPopupWhitelistedServices.includes(popups.data(index, roles.NotifyRcNameRole))
    }

    function updateBanners(leavingDnd = false, closingCenter = false): void {
        if (!popups || !selection) return
        const roles = Notifications.Notifications
        const ids = []
        const expire = []
        let overlay = false
        for (let row = 0; row < popups.rowCount(); row++) {
            const index = popups.index(row, 0)
            const urgency = popups.data(index, roles.UrgencyRole)
            const wasInhibited = popups.data(index, roles.WasAddedDuringInhibitionRole)
            if (centerOpen || (closingCenter && wasInhibited)
                || !bannerAllowed(index, urgency, dnd || (leavingDnd && wasInhibited))) {
                expire.push(row)
            } else if (ids.length < 3) {
                ids.push(popups.data(index, roles.IdRole))
                overlay = overlay || urgency === roles.CriticalUrgency
                    || (urgency === roles.NormalUrgency && !settings.inhibitNotificationsWhenFullscreen)
            }
        }
        if (ids.length !== selection.ids.length || ids.some((id, index) => id !== selection.ids[index]))
            selection.ids = ids
        selection.overlay = overlay
        for (const row of expire.reverse())
            expirePopup(popups.index(row, 0))
    }

    function toggleQuiet() {
        settings.notificationsInhibitedUntil = quiet ? undefined : new Date(Date.now() + 60 * 60 * 1000)
        settings.save()
        refreshInhibition()
    }

    function indexForNotification(feed: Notifications.Notifications, row: int, notificationId: var): var {
        if (notificationId === undefined || notificationId === null) return null
        const index = feed.index(row, 0)
        return index.valid && feed.data(index, Notifications.Notifications.IdRole) === notificationId ? index : null
    }

    function dismissPopup(index: var) {
        retirePopup(index, true)
    }

    function expirePopup(index: var) {
        retirePopup(index, false)
    }

    function retirePopup(index: var, closeTransient: bool) {
        if (!index?.valid) return

        // Retain live actions the same way Plasma does when a banner times out.
        const roles = Notifications.Notifications
        const keepActions = popups.data(index, roles.ResidentRole) || popups.data(index, roles.HasDefaultActionRole)
            || popups.data(index, roles.HasReplyActionRole) || (popups.data(index, roles.ActionNamesRole)?.length ?? 0) > 0
        if (!closeTransient && replyDrafts.has(popups.data(index, roles.IdRole))) {
            popups.stopTimeout(index)
            popups.setData(index, true, roles.ExpiredRole)
        } else if (popups.data(index, roles.TransientRole)) {
            if (closeTransient)
                popups.close(index)
            else
                popups.expire(index)
        } else if (keepActions) {
            popups.stopTimeout(index)
            popups.setData(index, true, roles.ExpiredRole)
        } else {
            popups.expire(index)
        }
    }

    function playSound(index, notificationId): void {
        if (!index?.valid || soundHandled.has(notificationId)) return
        soundHandled.add(notificationId)
        if (!dnd && !centerOpen)
            popups.playSoundHint(index)
    }

    function storeReply(id, recipient, text): void {
        if (recipient && text)
            replyDrafts.set(id, { recipient, text })
        else
            discardReply(id, recipient)
    }

    function discardReply(id, recipient): void {
        if (replyDrafts.get(id)?.recipient !== recipient) return
        replyDrafts.delete(id)
        Qt.callLater(hideExpiredTransient)
    }

    function senderWindow(desktopEntry: string): var {
        const service = taskService
        if (!service || !desktopEntry) return null
        const tasks = service.tasks
        const roles = TaskManager.AbstractTasksModel
        const sender = service.desktopId(desktopEntry)
        let target = null
        let topStacking = -Infinity
        for (let row = 0; row < tasks.count; row++) {
            const index = tasks.makeModelIndex(row)
            if (service.desktopId(tasks.data(index, roles.AppId)) !== sender) continue
            for (const window of service.windowsAt(row)) {
                const stacking = Number(tasks.data(window.index, roles.StackingOrder) ?? -1)
                if (target === null || stacking > topStacking) {
                    topStacking = stacking
                    target = window.index
                }
            }
        }
        return target
    }

    function activateApplication(desktopEntry: string): bool {
        const index = senderWindow(desktopEntry)
        if (!index?.valid) return false
        PopupFocus.forget()
        taskService.tasks.requestActivate(index)
        return true
    }

    function hideExpiredTransient() {
        for (let row = transientNotifications.rowCount() - 1; row >= 0; row--) {
            const index = transientNotifications.index(row, 0)
            if (transientNotifications.data(index, Notifications.Notifications.ExpiredRole)
                && !replyDrafts.has(transientNotifications.data(index, Notifications.Notifications.IdRole)))
                transientNotifications.setData(index, true, Notifications.Notifications.DismissedRole)
        }
    }

    function clearHistory() {
        for (let row = history.rowCount() - 1; row >= 0; row--) {
            const index = history.index(row, 0)
            if (!history.data(index, Notifications.Notifications.IsInGroupRole))
                history.close(index)
        }
    }
}
