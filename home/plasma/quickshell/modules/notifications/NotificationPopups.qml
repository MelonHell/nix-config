import QtQuick
import Quickshell
import Quickshell.Wayland
import org.kde.taskmanager as Tasks
import qs.design
import qs.services

PanelWindow {
    id: window

    required property var tasks
    property rect taskScreenGeometry
    property string lastFocusedScreen
    readonly property var screens: Quickshell.screens.filter(screen => screen.name && screen.width > 0 && screen.height > 0)
    readonly property ShellScreen focusedScreen: {
        for (const screen of ToplevelManager.activeToplevel?.screens ?? []) {
            const connected = screens.find(output => output === screen)
            if (connected)
                return connected
        }

        const geometry = taskScreenGeometry
        return screens.find(screen => screen.x === geometry.x && screen.y === geometry.y
            && screen.width === geometry.width && screen.height === geometry.height) ?? null
    }
    readonly property ShellScreen targetScreen: focusedScreen ?? screens.find(screen => screen.name === lastFocusedScreen) ?? screens[0] ?? null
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
    function updateTaskScreenGeometry() {
        const active = tasks.activeTask
        taskScreenGeometry = active.valid ? tasks.data(active, Tasks.AbstractTasksModel.ScreenGeometry) ?? Qt.rect(0, 0, 0, 0) : Qt.rect(0, 0, 0, 0)
    }

    screen: targetScreen
    anchors { top: true; right: true }
    margins { top: Theme.menuBarHeight + 6; right: 8 }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "new-ui-notifications"
    WlrLayershell.keyboardFocus: replying ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"
    visible: targetScreen !== null && !NotificationService.popupsSuppressed && banners.count > 0
    implicitWidth: Math.max(1, Math.min(Theme.notificationCardWidth + 2 * Theme.notificationSideInset,
        (targetScreen?.width ?? 1) - 2 * margins.right))
    implicitHeight: Math.max(1, Math.min(cards.implicitHeight, Math.floor((targetScreen?.height ?? 1) * 0.6)))

    Connections {
        target: window.tasks
        function onActiveTaskChanged() { Qt.callLater(window.updateTaskScreenGeometry) }
        function onModelReset() { Qt.callLater(window.updateTaskScreenGeometry) }
        function onDataChanged(topLeft, bottomRight, roles) {
            if (!roles.length || roles.includes(Tasks.AbstractTasksModel.ScreenGeometry))
                Qt.callLater(window.updateTaskScreenGeometry)
        }
    }
    Component.onCompleted: Qt.callLater(updateTaskScreenGeometry)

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
            x: Theme.notificationSideInset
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
                    readonly property var updated: model.updated
                    property var handledId: null
                    width: cards.width
                    height: item?.implicitHeight ?? 0
                    visible: active
                    active: index < 3 && !model.wasAddedDuringInhibition
                        && !NotificationService.popupsSuppressed && window.targetScreen !== null

                    function refreshTimeout() {
                        if (!item)
                            return
                        const row = NotificationService.popups.index(index, 0)
                        if (row.valid) {
                            NotificationService.popups.stopTimeout(row)
                            if (timer.running)
                                timer.restart()
                        }
                    }

                    function releaseTimeout() {
                        if (handledId !== null) {
                            NotificationService.popups.startTimeout(handledId)
                            handledId = null
                        }
                    }

                    onUpdatedChanged: Qt.callLater(refreshTimeout)
                    onActiveChanged: if (!active) releaseTimeout()
                    onLoaded: {
                        handledId = model.notificationId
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
                        interval: banner.model.timeout === -1 ? NotificationService.settings.popupTimeout : banner.model.timeout
                        running: window.visible && !!banner.item && interval > 0 && !banner.item.hovered
                        onTriggered: NotificationService.expirePopup(banner.index)
                    }
                }
            }
        }
    }
}
