import QtQuick
import NewUi.Material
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
    signal searchRequested()
    readonly property bool otherPopupVisible: appBar.menuVisible || tray.menuVisible || operationsButton.selected || devicesButton.selected
        || layoutButton.selected || volumeButton.selected || power.visible || connections.visible || controlCenter.visible

    anchors { top: true; left: true; right: true }
    // Keep the popup anchor's transparent row inside the layer surface.
    implicitHeight: Theme.menuBarHeight + 1
    // Maximized windows can reach the bar's resting area in either visibility state.
    exclusiveZone: 0
    color: "transparent"
    contentItem.clip: true
    WlrLayershell.namespace: "dock"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: clockButton.selected || tray.overflowVisible || operationsButton.selected || devicesButton.selected
        ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    mask: Region {
        width: panel.width
        height: Math.max(autoHide.revealThickness, barRegion.height)
    }
    BackgroundEffect.blurRegion: barRegion.height > 0 ? barRegion : null

    Region {
        id: barRegion
        width: panel.width
        height: Math.max(0, Math.round(bar.height + bar.y))
    }
    EdgeAutoHide {
        id: autoHide
        screenRegion: panel.screen ? Qt.rect(panel.screen.x, panel.screen.y, panel.screen.width, Theme.menuBarHeight)
            : Qt.rect(0, 0, 0, 0)
        dodgeWindows: true
        hovered: hover.hovered || pointerPresence.hovered
        held: panel.otherPopupVisible || clockButton.selected
    }
    HoverHandler { id: hover; parent: panel.contentItem; blocking: false }
    // A native popup grab can suppress Enter even when its closing click reaches the bar.
    PointerPresence {
        id: pointerPresence
        width: panel.width
        height: Theme.menuBarHeight
    }

    StatusPopoverAnchor {
        id: trayAnchor
        x: indicators.x + tray.x + tray.overflowButton.x
        button: tray.overflowButton
    }
    StatusPopoverAnchor {
        id: operationsAnchor
        x: indicators.x + fixedIndicators.x + operationsButton.x
        button: operationsButton
    }
    StatusPopoverAnchor {
        id: devicesAnchor
        x: indicators.x + fixedIndicators.x + devicesButton.x
        button: devicesButton
    }
    StatusPopoverAnchor {
        id: volumeAnchor
        x: indicators.x + fixedIndicators.x + volumeButton.x
        button: volumeButton
    }
    StatusPopoverAnchor {
        id: controlAnchor
        x: indicators.x + fixedIndicators.x + controlButton.x
        button: controlButton
    }
    StatusPopoverAnchor {
        id: clockAnchor
        x: indicators.x + fixedIndicators.x + clockButton.x
        button: clockButton
    }

    Rectangle {
        id: bar
        width: parent.width
        height: Theme.menuBarHeight
        y: autoHide.hidden ? -height : 0
        color: Theme.colors.barTint
        Behavior on y { NumberAnimation { duration: autoHide.transitionDuration; easing.type: Easing.OutCubic } }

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
            StatusTray {
                id: tray
                // Keep room for application headings, capped so the tray can use half the panel.
                availableWidth: {
                    const remaining = bar.width - indicators.anchors.rightMargin - fixedIndicators.width
                    const headingsWidth = headings.anchors.leftMargin + headings.anchors.rightMargin
                        + Math.min(appBar.implicitWidth, bar.width / 2)
                    return Math.max(Math.min(cellWidth, remaining), remaining - headingsWidth)
                }
                screenHeight: panel.screen?.height ?? 0
                popupAnchor: trayAnchor
            }
            Row {
                id: fixedIndicators
                FileOperationsButton { id: operationsButton; popupAnchor: operationsAnchor }
                RemovableDevicesButton { id: devicesButton; popupAnchor: devicesAnchor }
                VolumeButton { id: volumeButton; popupAnchor: volumeAnchor }
                KeyboardLayoutButton { id: layoutButton }
                StatusButton {
                    id: batteryButton
                    visible: SystemStatus.battery.isPresent && SystemStatus.battery.isLaptopBattery
                    symbol: "battery"
                    text: I18n.strings.battery.arg(Math.round(SystemStatus.battery.percentage * 100))
                    selected: power.visible
                    onClicked: openMenu(power)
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
                    onClicked: openMenu(connections)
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
                StatusButton { symbol: "search"; text: I18n.strings.search; onClicked: panel.searchRequested() }
                StatusButton {
                    id: controlButton
                    symbol: "controls"
                    text: I18n.strings.controlCenter
                    selected: controlCenter.visible
                    onClicked: controlCenter.open()
                    ControlCenter { id: controlCenter; parent: controlAnchor }
                }
                ClockButton {
                    id: clockButton
                    tasks: panel.application.tasks
                    targetScreen: panel.screen
                    popupAnchor: clockAnchor
                    otherPopupVisible: panel.otherPopupVisible
                    onPopupClosedByPointer: Qt.callLater(pointerPresence.retainHover)
                }
            }
        }
    }
}
