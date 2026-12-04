import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Networking
import qs.design
import qs.i18n
import qs.services

PanelWindow {
    id: panel
    required property ApplicationMenu application
    signal applicationsRequested()
    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.menuBarHeight
    exclusiveZone: implicitHeight
    color: Theme.colors.barTint
    WlrLayershell.namespace: "new-ui-statusbar"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    BackgroundEffect.blurRegion: Region { item: panel.contentItem }

    Flickable {
        id: headings
        anchors { left: parent.left; leftMargin: appBar.labelGap / 2; right: indicators.left; rightMargin: 4; top: parent.top; bottom: parent.bottom }
        clip: true
        contentWidth: appBar.implicitWidth
        boundsBehavior: Flickable.StopAtBounds
        ApplicationBar { id: appBar; application: panel.application; onApplicationsRequested: panel.applicationsRequested() }
    }
    Row {
        id: indicators
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        StatusTray {}
        StatusButton {
            id: layoutButton
            readonly property var keyboard: SystemStatus.keyboard
            readonly property var current: keyboard.layoutsList[keyboard.layout]
            visible: keyboard.layoutsList.length > 1
            text: (current?.displayName || current?.shortName || "").toUpperCase()
            Accessible.name: current?.longName || text
            selected: layouts.visible
            onClicked: layouts.popup(this, width - layouts.width, height)
            ShellMenu {
                id: layouts
                Repeater {
                    model: layoutButton.keyboard.layoutsList
                    ShellMenuItem {
                        required property var modelData
                        required property int index
                        text: modelData.longName
                        checkable: true
                        checked: layoutButton.keyboard.layout === index
                        onTriggered: layoutButton.keyboard.layout = index
                    }
                }
            }
        }
        StatusButton {
            id: batteryButton
            visible: SystemStatus.battery.isPresent && SystemStatus.battery.isLaptopBattery
            symbol: "battery"
            text: I18n.strings.battery.arg(Math.round(SystemStatus.battery.percentage * 100))
            selected: power.visible
            onClicked: power.popup(this, width - power.width, height)
            ShellMenu {
                id: power
                ShellMenuItem { text: batteryButton.text; enabled: false }
                ShellMenuItem { text: I18n.strings.powerSettings; onTriggered: SystemStatus.settings("kcm_powerdevilprofilesconfig") }
            }
        }
        StatusButton {
            symbol: SystemStatus.networkIcon
            text: SystemStatus.networkName
            selected: connections.visible
            onClicked: connections.popup(this, width - connections.width, height)
            ShellMenu {
                id: connections
                ShellMenuItem { text: SystemStatus.networkName; enabled: false }
                ShellMenuItem {
                    visible: !!SystemStatus.wifi
                    height: visible ? implicitHeight : 0
                    text: I18n.strings.wifi
                    checkable: true
                    checked: Networking.wifiEnabled
                    onTriggered: Networking.wifiEnabled = !Networking.wifiEnabled
                }
                ShellMenuSeparator {}
                ShellMenuItem { text: I18n.strings.networkSettings; onTriggered: SystemStatus.settings("kcm_networkmanagement") }
            }
        }
        StatusButton { symbol: "search"; text: I18n.strings.search; onClicked: Quickshell.execDetached(["krunner"]) }
        StatusButton {
            symbol: "controls"
            text: I18n.strings.controlCenter
            selected: controlCenter.visible
            onClicked: controlCenter.open()
            ControlCenter { id: controlCenter }
        }
        StatusButton {
            text: SystemStatus.clock.date.toLocaleString(Qt.locale(I18n.language), "ddd d MMM  HH:mm")
            selected: calendar.visible
            onClicked: calendar.open()
            CalendarPopup { id: calendar }
        }
    }
}
