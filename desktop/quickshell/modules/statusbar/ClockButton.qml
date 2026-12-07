import QtQuick
import QtQuick.Controls.Basic as Controls
import Quickshell
import qs.design
import qs.i18n
import qs.modules.notifications as Notifications
import qs.services

StatusButton {
    id: clockButton
    required property ShellScreen targetScreen
    required property StatusPopoverAnchor popupAnchor
    signal popupClosedByPointer()
    readonly property var language: Qt.locale(I18n.language)
    text: language.toString(SystemStatus.clock.date, "ddd d MMM") + "  " + language.toString(SystemStatus.clock.date, language.timeFormat(Locale.ShortFormat))
    Accessible.name: text + ", " + I18n.strings.notificationCenter
    Accessible.description: I18n.strings.clockCalendarHint
    selected: notificationCenter.visible || calendar.visible
    function toggleNotifications(fromPointer = false) {
        if (notificationCenter.visible) {
            notificationCenter.close()
            if (fromPointer) popupClosedByPointer()
        } else {
            calendar.close()
            notificationCenter.open()
        }
    }
    function toggleCalendar(fromPointer = false) {
        if (calendar.visible) {
            calendar.close()
            if (fromPointer) popupClosedByPointer()
        } else {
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
        parent: notificationAnchor
        targetScreen: clockButton.targetScreen
        closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutsideParent
        x: 0
        y: 0
        onAboutToShow: clockButton.popupAnchor.controller.show(notificationCenter)
        onClosed: clockButton.popupAnchor.controller.hide(notificationCenter)
        Shortcut {
            sequence: "Escape"
            enabled: notificationCenter.visible
                && typeof notificationCenter.contentItem.Window.window?.activeFocusItem?.inputMethodComposing === "undefined"
            onActivated: notificationCenter.close()
        }
    }
    Item {
        id: notificationAnchor
        parent: clockButton.popupAnchor
        x: clockButton.popupAnchor.popupX(notificationCenter.width)
        y: Theme.metrics.menuBarPopupGap + 6
        width: 1
        height: 1
    }
    CalendarPopup {
        id: calendar
        anchorItem: clockButton.popupAnchor
        Shortcut {
            sequence: "Escape"
            enabled: calendar.visible
            onActivated: calendar.close()
        }
    }
}
