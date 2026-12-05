import QtQuick
import QtQuick.Controls.Basic as Controls
import Quickshell
import qs.i18n
import qs.modules.notifications as Notifications
import qs.services

StatusButton {
    id: clockButton
    required property TaskService taskService
    required property ShellScreen targetScreen
    required property Item popupAnchor
    property bool otherPopupVisible: false
    signal popupClosedByPointer()
    text: SystemStatus.clock.date.toLocaleString(Qt.locale(I18n.language), "ddd d MMM  HH:mm")
    Accessible.name: text + ", " + I18n.strings.notificationCenter
    Accessible.description: I18n.strings.clockCalendarHint
    selected: notificationCenter.visible || calendar.visible
    PopupFocus {
        id: popupFocus
        taskService: clockButton.taskService
        blocked: clockButton.selected || clockButton.otherPopupVisible
    }
    function toggleNotifications(fromPointer = false) {
        if (notificationCenter.visible) {
            notificationCenter.close()
            if (fromPointer) popupClosedByPointer()
        } else {
            if (!calendar.visible) popupFocus.remember()
            calendar.close()
            notificationCenter.open()
        }
    }
    function toggleCalendar(fromPointer = false) {
        if (calendar.visible) {
            calendar.close()
            if (fromPointer) popupClosedByPointer()
        } else {
            if (!notificationCenter.visible) popupFocus.remember()
            notificationCenter.close()
            calendar.open()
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
        onClosed: popupFocus.restore()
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
        onClosed: popupFocus.restore()
        Shortcut {
            sequence: "Escape"
            enabled: calendar.visible
            onActivated: calendar.close()
        }
    }
}
