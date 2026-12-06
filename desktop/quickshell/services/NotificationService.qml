pragma Singleton
import QtQuick
import Quickshell
import org.kde.notificationmanager as Notifications

Singleton {
    id: service

    property QtObject activeCenter
    readonly property ShellScreen centerScreen: activeCenter?.targetScreen ?? null
    readonly property alias quiet: inhibition.quiet
    readonly property alias popupsSuppressed: inhibition.popupsSuppressed

    readonly property Notifications.Settings settings: Notifications.Settings {
        onNotificationsInhibitedUntilChanged: service.refreshInhibition()
        onNotificationsInhibitedByApplicationChanged: service.refreshInhibition()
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

        onRowsInserted: if (service.popupsSuppressed) Qt.callLater(service.retireInhibitedPopups)
        onDataChanged: (first, last, roles) => {
            if (service.popupsSuppressed && roles.length === 0)
                Qt.callLater(service.retireInhibitedPopups)
        }
    }

    QtObject {
        id: inhibition
        property bool quiet: false
        property bool popupsSuppressed: false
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
        function onValidChanged() { service.refreshInhibition() }
    }

    Component.onCompleted: refreshInhibition()
    onCenterScreenChanged: refreshInhibition()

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
        const suppressed = manual || settings.notificationsInhibitedByApplication || !!centerScreen
        const started = suppressed && !inhibition.popupsSuppressed
        inhibition.quiet = manual
        inhibition.popupsSuppressed = suppressed
        if (Notifications.Server.valid)
            Notifications.Server.inhibited = suppressed
        if (started && popups)
            for (let row = popups.rowCount() - 1; row >= 0; row--)
                expirePopup(popups.index(row, 0))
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

    function clearHistory() {
        for (let row = history.rowCount() - 1; row >= 0; row--) {
            const index = history.index(row, 0)
            if (!history.data(index, Notifications.Notifications.IsInGroupRole))
                history.close(index)
        }
    }
}
