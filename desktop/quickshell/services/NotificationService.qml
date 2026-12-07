pragma Singleton
import QtQuick
import Quickshell
import org.kde.notificationmanager as Notifications
import org.kde.taskmanager as TaskManager

Singleton {
    id: service

    property TaskService taskService
    property QtObject activeCenter
    // Cards read it so that "today" turns into a date after midnight.
    readonly property SystemClock clock: SystemClock { precision: SystemClock.Minutes }
    readonly property ShellScreen centerScreen: activeCenter?.targetScreen ?? null
    // The open center covers the banners' place, so they stay hidden while it is shown.
    readonly property bool centerOpen: !!centerScreen
    readonly property alias quiet: inhibition.quiet
    // Do-not-disturb from any source: the hour set in the shell, an application, a fullscreen window or mirrored screens.
    readonly property bool dnd: quiet || settings.notificationsInhibitedByApplication
        || (settings.inhibitNotificationsWhenFullscreen && settings.fullscreenFocused)
        || (settings.inhibitNotificationsWhenScreensMirrored && settings.screensMirrored)
    readonly property bool inhibited: dnd || centerOpen

    readonly property Notifications.Settings settings: Notifications.Settings {
        onNotificationsInhibitedUntilChanged: service.refreshQuiet()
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
        whitelistedDesktopEntries: service.dnd ? service.settings.doNotDisturbPopupWhitelistedApplications : []
        whitelistedNotifyRcNames: service.dnd ? service.settings.doNotDisturbPopupWhitelistedServices : []
        sortMode: Notifications.Notifications.SortByTypeAndUrgency
        // Without these the urgencies below are skipped for rows added during do-not-disturb (the filter ignores them by default).
        showAddedDuringInhibition: false
        ignoreBlacklistDuringInhibition: false
        // Same rules as Plasma's popups: critical only with the setting, normal outside do-not-disturb, low on request.
        urgencies: {
            let allowed = 0
            if (!service.dnd || service.settings.criticalPopupsInDoNotDisturbMode)
                allowed |= Notifications.Notifications.CriticalUrgency
            if (!service.dnd)
                allowed |= Notifications.Notifications.NormalUrgency
            if (!service.dnd && service.settings.lowPriorityPopups)
                allowed |= Notifications.Notifications.LowUrgency
            return allowed
        }

        onRowsInserted: if (service.centerOpen || !service.dnd) Qt.callLater(service.retireInhibitedPopups)
        onDataChanged: (first, last, roles) => {
            if ((service.centerOpen || !service.dnd) && roles.length === 0)
                Qt.callLater(service.retireInhibitedPopups)
        }
    }

    QtObject {
        id: inhibition
        property bool quiet: false
    }

    // Fires when the hour of quiet ends; Timer.interval is a 32-bit count of milliseconds.
    Timer {
        id: quietEnd
        onTriggered: service.refreshQuiet()
    }

    Connections {
        target: Notifications.Server
        function onValidChanged() { service.syncServer() }
    }

    // The timer does not count the time the machine slept.
    Connections {
        target: service.clock
        function onDateChanged() { service.refreshQuiet() }
    }

    // A step of the wall clock moves the end of the quiet hour.
    Connections {
        target: SystemState
        function onWallClockChanged() { service.refreshQuiet() }
    }

    Component.onCompleted: {
        refreshQuiet()
        syncServer()
    }
    onInhibitedChanged: syncServer()
    // What arrived during do-not-disturb returns to the popups once the urgencies allow it; it was never shown, so it expires.
    onDndChanged: if (!dnd) Qt.callLater(retireInhibitedPopups)
    onCenterOpenChanged: {
        if (centerOpen)
            for (let row = popups.rowCount() - 1; row >= 0; row--)
                expirePopup(popups.index(row, 0))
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

    function refreshQuiet() {
        const left = (settings.notificationsInhibitedUntil?.getTime() ?? 0) - Date.now()
        inhibition.quiet = left > 0
        if (left > 0) {
            quietEnd.interval = Math.min(left, 0x7fffffff)
            quietEnd.restart()
        } else {
            quietEnd.stop()
        }
    }

    function syncServer() {
        if (Notifications.Server.valid)
            Notifications.Server.inhibited = inhibited
    }

    function toggleQuiet() {
        settings.notificationsInhibitedUntil = quiet ? undefined : new Date(Date.now() + 60 * 60 * 1000)
        settings.save()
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
        if (popups.data(index, roles.TransientRole)) {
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

    readonly property var soundPlayed: new Set()

    // The sound belongs to the banner that is shown: once per notification, muted during do-not-disturb.
    function playSound(index: var, notificationId: var) {
        if (dnd || !index?.valid || soundPlayed.has(notificationId)) return
        if (soundPlayed.size > 500) soundPlayed.clear()
        soundPlayed.add(notificationId)
        popups.playSoundHint(index)
    }

    function retireInhibitedPopups() {
        for (let row = popups.rowCount() - 1; row >= 0; row--) {
            const index = popups.index(row, 0)
            if (popups.data(index, Notifications.Notifications.WasAddedDuringInhibitionRole))
                expirePopup(index)
        }
    }

    function hideExpiredTransient() {
        for (let row = transientNotifications.rowCount() - 1; row >= 0; row--) {
            const index = transientNotifications.index(row, 0)
            if (transientNotifications.data(index, Notifications.Notifications.ExpiredRole))
                transientNotifications.setData(index, true, Notifications.Notifications.DismissedRole)
        }
    }

    // Rows of the dock model also include launchers of pinned applications; only windows count.
    function applicationRow(desktopEntry: string): int {
        const tasks = taskService?.tasks
        const roles = TaskManager.AbstractTasksModel
        if (!tasks || !desktopEntry) return -1
        for (let row = 0; row < tasks.count; row++) {
            const index = tasks.makeModelIndex(row)
            if (tasks.data(index, roles.AppId) === desktopEntry + ".desktop"
                    && (tasks.data(index, roles.IsWindow) || tasks.data(index, roles.IsGroupParent)))
                return row
        }
        return -1
    }

    // Plasma's fallback for a notification without a default action: raise the application's window.
    function activateApplication(desktopEntry: string): bool {
        const row = applicationRow(desktopEntry)
        if (row < 0) return false
        const tasks = taskService.tasks
        const roles = TaskManager.AbstractTasksModel
        const parent = tasks.makeModelIndex(row)
        let target = parent
        if (tasks.data(parent, roles.IsGroupParent)) {
            // The window highest in the stacking order is the one used last.
            let topStacking = -1
            target = null
            for (let child = 0; child < tasks.rowCount(parent); child++) {
                const index = tasks.makeModelIndex(row, child)
                const stacking = tasks.data(index, roles.StackingOrder)
                if (stacking > topStacking) {
                    target = index
                    topStacking = stacking
                }
            }
        }
        if (!target) return false
        tasks.requestActivate(target)
        return true
    }

    function clearHistory() {
        for (let row = history.rowCount() - 1; row >= 0; row--) {
            const index = history.index(row, 0)
            if (!history.data(index, Notifications.Notifications.IsInGroupRole))
                history.close(index)
        }
    }
}
