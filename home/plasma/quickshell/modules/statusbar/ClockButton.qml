import QtQuick
import QtQuick.Controls.Basic as Controls
import Quickshell
import Quickshell.Wayland
import org.kde.taskmanager as Tasks
import qs.i18n
import qs.modules.notifications as Notifications
import qs.services

StatusButton {
    id: clockButton
    property string previousWindowId: ""
    property var previousToplevel: null
    property bool focusChanged: false
    required property var tasks
    required property ShellScreen targetScreen
    required property Item popupAnchor
    property bool otherPopupVisible: false
    signal popupClosedByPointer()
    text: SystemStatus.clock.date.toLocaleString(Qt.locale(I18n.language), "ddd d MMM  HH:mm")
    Accessible.name: text + ", " + I18n.strings.notificationCenter
    Accessible.description: I18n.strings.clockCalendarHint
    selected: notificationCenter.visible || calendar.visible
    function windowId(index) {
        if (!index?.valid || !tasks.data(index, Tasks.AbstractTasksModel.IsWindow)) return ""
        return String(tasks.data(index, Tasks.AbstractTasksModel.WinIdList)?.[0] || "")
    }
    function rememberFocus() {
        previousWindowId = windowId(tasks.activeTask)
        previousToplevel = ToplevelManager.activeToplevel
        focusChanged = false
    }
    function findWindow(id) {
        for (let row = 0; row < tasks.count; ++row) {
            const index = tasks.makeModelIndex(row)
            if (windowId(index) === id) return index
            const children = tasks.data(index, Tasks.AbstractTasksModel.ChildCount) || 0
            for (let child = 0; child < children; ++child) {
                const index = tasks.makeModelIndex(row, child)
                if (windowId(index) === id) return index
            }
        }
        return null
    }
    function restoreFocus() {
        const id = previousWindowId
        const toplevel = previousToplevel
        Qt.callLater(() => {
            const active = windowId(tasks.activeTask)
            if (!id || focusChanged || (active && active !== id) || notificationCenter.visible || calendar.visible
                    || otherPopupVisible || NotificationService.centerScreen
                    || (ToplevelManager.activeToplevel && ToplevelManager.activeToplevel !== toplevel)) return
            const index = findWindow(id)
            if (index?.valid) tasks.requestActivate(index)
        })
    }
    function toggleNotifications(fromPointer = false) {
        if (notificationCenter.visible) {
            notificationCenter.close()
            if (fromPointer) popupClosedByPointer()
        } else {
            if (!calendar.visible) rememberFocus()
            calendar.close()
            notificationCenter.open()
        }
    }
    function toggleCalendar(fromPointer = false) {
        if (calendar.visible) {
            calendar.close()
            if (fromPointer) popupClosedByPointer()
        } else {
            if (!notificationCenter.visible) rememberFocus()
            notificationCenter.close()
            calendar.open()
        }
    }
    Connections {
        target: clockButton.tasks
        function onActiveTaskChanged() {
            const active = clockButton.windowId(clockButton.tasks.activeTask)
            if (active && active !== clockButton.previousWindowId) clockButton.focusChanged = true
        }
    }
    onClicked: toggleNotifications()
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Menu || (event.key === Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier))) {
            toggleCalendar()
            event.accepted = true
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            toggleNotifications()
            event.accepted = true
        }
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton | (notificationCenter.visible ? Qt.LeftButton : Qt.NoButton)
        onPressed: mouse => {
            if (mouse.button === Qt.RightButton) clockButton.toggleCalendar(mouse.source === Qt.MouseEventNotSynthesized)
        }
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton) clockButton.toggleNotifications(mouse.source === Qt.MouseEventNotSynthesized)
        }
    }
    Notifications.NotificationCenter {
        id: notificationCenter
        parent: clockButton.popupAnchor
        targetScreen: clockButton.targetScreen
        closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutsideParent
        onClosed: clockButton.restoreFocus()
        Shortcut {
            sequence: "Escape"
            enabled: notificationCenter.visible
                && typeof notificationCenter.contentItem.Window.window?.activeFocusItem?.inputMethodComposing === "undefined"
            onActivated: notificationCenter.close()
        }
    }
    CalendarPopup {
        id: calendar
        parent: clockButton.popupAnchor
        closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutsideParent
        onClosed: clockButton.restoreFocus()
        Shortcut {
            sequence: "Escape"
            enabled: calendar.visible
            onActivated: calendar.close()
        }
    }
}
