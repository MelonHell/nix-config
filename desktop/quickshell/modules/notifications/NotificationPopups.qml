import QtQuick
import Quickshell
import Quickshell.Wayland
import org.kde.notificationmanager as KDE
import qs.design
import qs.services

PanelWindow {
    id: window

    required property TaskService taskService
    property string lastFocusedScreen
    readonly property var screens: taskService?.connectedScreens ?? []
    readonly property ShellScreen focusedScreen: taskService?.activeScreen ?? null
    readonly property ShellScreen targetScreen: focusedScreen ?? screens.find(screen => screen.name === lastFocusedScreen) ?? screens[0] ?? null
    // Not from the cards' height: an invisible window is never laid out, so the height would stay zero.
    readonly property bool hasBanners: {
        for (let i = 0; i < banners.count; i++) {
            if (banners.itemAt(i)?.active)
                return true
        }
        return false
    }
    // Plasma's rule (Globals.qml isCritical): critical, or normal while fullscreen does not silence notifications.
    readonly property bool hasCriticalBanner: {
        for (let i = 0; i < banners.count; i++) {
            const banner = banners.itemAt(i)
            if (!banner?.active) continue
            const urgency = banner.model?.urgency
            if (urgency === KDE.Notifications.CriticalUrgency
                    || (urgency === KDE.Notifications.NormalUrgency && !NotificationService.settings.inhibitNotificationsWhenFullscreen))
                return true
        }
        return false
    }
    readonly property bool replying: {
        for (let i = 0; i < banners.count; i++) {
            if (banners.itemAt(i)?.item?.replying)
                return true
        }
        return false
    }

    onFocusedScreenChanged: {
        if (focusedScreen)
            lastFocusedScreen = focusedScreen.name
    }
    screen: targetScreen
    anchors { top: true; right: true }
    margins { top: Theme.metrics.menuBarHeight + 6; right: 8 }
    exclusionMode: ExclusionMode.Ignore
    // Overlay is drawn over fullscreen windows but also over the bar's popups, so only critical banners take it.
    WlrLayershell.layer: hasCriticalBanner ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.namespace: "new-ui-notifications"
    WlrLayershell.keyboardFocus: replying ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"
    visible: targetScreen !== null && !NotificationService.centerOpen && hasBanners
    implicitWidth: Math.max(1, Math.min(Theme.metrics.notificationCardWidth + 2 * Theme.metrics.notificationSideInset,
        (targetScreen?.width ?? 1) - 2 * margins.right))
    implicitHeight: Math.max(1, Math.min(cards.implicitHeight, Math.floor((targetScreen?.height ?? 1) * 0.6)))

    Binding {
        target: NotificationService.popups
        property: "window"
        value: cards.Window.window
        when: window.visible
    }

    Flickable {
        id: viewport
        anchors.fill: parent
        contentWidth: width
        contentHeight: cards.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Column {
            id: cards
            x: Theme.metrics.notificationSideInset
            width: Math.max(1, viewport.width - 2 * x)
            spacing: 4

            Repeater {
                id: banners
                model: NotificationService.popups
                onItemRemoved: (index, item) => item.releaseTimeout()

                Loader {
                    id: banner

                    required property int index
                    required property var model
                    readonly property var updated: model?.updated
                    readonly property var notificationId: model?.notificationId
                    property var handledId: null
                    width: cards.width
                    height: item?.implicitHeight ?? 0
                    visible: active
                    // Rows added during do-not-disturb reach the model only when the settings let them show.
                    active: index < 3 && !!model && (!model.wasAddedDuringInhibition || NotificationService.dnd)
                        && !NotificationService.centerOpen && window.targetScreen !== null

                    function refreshTimeout() {
                        if (!item)
                            return
                        const notification = NotificationService.indexForNotification(NotificationService.popups, index, notificationId)
                        if (!notification) return

                        if (handledId !== notificationId) {
                            releaseTimeout()
                            handledId = notificationId
                        }
                        NotificationService.popups.stopTimeout(notification)
                        if (timer.running) timer.restart()
                    }

                    function releaseTimeout() {
                        if (handledId !== null) {
                            NotificationService.popups.startTimeout(handledId)
                            handledId = null
                        }
                    }

                    onUpdatedChanged: Qt.callLater(refreshTimeout)
                    onNotificationIdChanged: Qt.callLater(refreshTimeout)
                    onIndexChanged: if (handledId !== notificationId) Qt.callLater(refreshTimeout)
                    onActiveChanged: if (!active) releaseTimeout()
                    onLoaded: {
                        if (model.wasAddedDuringInhibition) model.wasAddedDuringInhibition = false
                        NotificationService.playSound(NotificationService.indexForNotification(NotificationService.popups, index, notificationId), notificationId)
                        refreshTimeout()
                    }

                    sourceComponent: NotificationCard {
                        feed: NotificationService.popups
                        row: banner.index
                        entry: banner.model
                        popup: true
                    }

                    Timer {
                        id: timer
                        readonly property int requestedTimeout: banner.model?.timeout ?? 0
                        interval: requestedTimeout === -1 ? NotificationService.settings.popupTimeout : requestedTimeout
                        running: window.visible && !!banner.item && interval > 0 && !banner.item.hovered
                            && banner.handledId !== null && banner.handledId === banner.notificationId
                        onTriggered: {
                            const notification = NotificationService.indexForNotification(NotificationService.popups,
                                banner.index, banner.handledId)
                            NotificationService.expirePopup(notification)
                        }
                    }
                }
            }
        }
    }
}
