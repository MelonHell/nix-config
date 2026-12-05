import QtQuick
import NewUi.Material
import Quickshell
import Quickshell.Wayland
import qs.design
import qs.i18n
import qs.services

PanelWindow {
    id: panel
    required property ApplicationMenu application
    signal applicationsRequested()
    signal searchRequested()
    readonly property bool otherPopupVisible: appBar.menuSession || tray.menuVisible || operationsButton.selected || devicesButton.selected
        || layouts.visible || volumeButton.selected || power.visible || controlCenter.visible || captureButton.selected
    readonly property bool popupVisible: otherPopupVisible || clockButton.selected

    anchors { top: true; left: true; right: true }
    // Keep the popup anchor's transparent row inside the layer surface.
    implicitHeight: Theme.metrics.menuBarHeight + 1
    // Maximized windows can reach the bar's resting area in either visibility state.
    exclusiveZone: 0
    color: "transparent"
    contentItem.clip: true
    WlrLayershell.namespace: "dock"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: appBar.menuSession || clockButton.selected || tray.overflowVisible || operationsButton.selected || devicesButton.selected
        || controlCenter.visible || captureButton.selected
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
        screenRegion: panel.screen ? Qt.rect(panel.screen.x, panel.screen.y, panel.screen.width, Theme.metrics.menuBarHeight)
            : Qt.rect(0, 0, 0, 0)
        dodgeWindows: true
        hovered: hover.hovered || pointerPresence.hovered
        held: panel.popupVisible
    }
    HoverHandler { id: hover; parent: panel.contentItem; blocking: false }
    // A native popup grab can suppress Enter even when its closing click reaches the bar.
    PointerPresence {
        id: pointerPresence
        width: panel.width
        height: Theme.metrics.menuBarHeight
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
        id: networkAnchor
        x: indicators.x + fixedIndicators.x + systemIndicators.x + button.x
        button: systemIndicators.networkButton
    }
    StatusPopoverAnchor {
        id: captureAnchor
        x: indicators.x + fixedIndicators.x + captureButton.x
        button: captureButton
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
        height: Theme.metrics.menuBarHeight
        y: autoHide.hidden ? -height : 0
        color: Theme.materials.menuBarTint
        Behavior on y { NumberAnimation { duration: autoHide.transitionDuration; easing.type: Easing.OutCubic } }

        Flickable {
            id: headings
            anchors { left: parent.left; leftMargin: appBar.labelGap / 2; right: indicators.left; rightMargin: 4; top: parent.top; bottom: parent.bottom }
            clip: true
            contentWidth: appBar.implicitWidth
            boundsBehavior: Flickable.StopAtBounds
            ApplicationBar {
                id: appBar
                application: panel.application
                popupVisible: panel.popupVisible
                onApplicationsRequested: panel.applicationsRequested()
            }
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
                screen: panel.screen
                panelContent: panel.contentItem
                popupAnchor: trayAnchor
            }
            Row {
                id: fixedIndicators
                FileOperationsButton { id: operationsButton; popupAnchor: operationsAnchor }
                RemovableDevicesButton { id: devicesButton; popupAnchor: devicesAnchor }
                VolumeButton { id: volumeButton; popupAnchor: volumeAnchor }
                StatusIndicators {
                    id: systemIndicators
                    readonly property var currentLayout: layouts.keyboard.layoutsList[layouts.keyboard.layout]

                    spacing: 0
                    buttonHeight: Theme.metrics.menuBarHeight
                    buttonPadding: 7
                    foreground: Theme.palette.text.label
                    highlight: Theme.palette.state.pressed
                    textFont: Theme.textFont
                    metrics: Theme.metrics
                    highlightOnHover: false
                    layoutVisible: true
                    layoutLabel: currentLayout?.shortName?.toLowerCase() === "us"
                        ? "U.S." : (currentLayout?.displayName?.trim() || currentLayout?.shortName?.trim() || "").toUpperCase()
                    layoutDescription: currentLayout?.longName?.trim() || layoutLabel || I18n.strings.keyboardLayouts
                    layoutSelected: layouts.visible
                    batteryPercent: SystemStatus.battery.isPresent && SystemStatus.battery.isLaptopBattery
                        ? Math.round(SystemStatus.battery.percentage * 100) : -1
                    batterySelected: power.visible
                    networkKind: NetworkStatus.networkIcon
                    networkLabel: NetworkStatus.networkName
                    networkLevel: networkKind === "wifi" && NetworkStatus.network
                        ? Math.ceil(NetworkStatus.network.signalStrength * 4) : -1
                    networkSelected: controlCenter.visible && controlCenter.opener === networkAnchor

                    onLayoutRequested: button => layouts.toggleBelow(button)
                    onBatteryRequested: button => power.toggleBelow(button)
                    onNetworkRequested: controlCenter.toggleFrom(networkAnchor, "wifi")

                    KeyboardLayoutMenu { id: layouts }
                    ShellMenu {
                        id: power
                        ShellMenuItem { text: I18n.strings.battery.arg(systemIndicators.batteryPercent); enabled: false }
                        ShellMenuItem { text: I18n.strings.powerSettings; onTriggered: SystemStatus.settings("kcm_powerdevilprofilesconfig") }
                    }
                }
                StatusButton { symbol: "search"; text: I18n.strings.search; onClicked: panel.searchRequested() }
                CaptureActivityButton {
                    id: captureButton
                    popupAnchor: captureAnchor
                    popupFocus: PopupFocus {
                        taskService: panel.application.taskService
                        blocked: panel.popupVisible
                    }
                }
                StatusButton {
                    id: controlButton
                    symbol: "controls"
                    text: I18n.strings.controlCenter
                    selected: controlCenter.visible && controlCenter.opener === controlAnchor
                    onClicked: controlCenter.toggleFrom(controlAnchor, "overview")
                    ControlCenter {
                        id: controlCenter
                        defaultAnchor: controlAnchor
                        screenHeight: panel.screen?.height ?? 480
                        popupFocus: PopupFocus {
                            taskService: panel.application.taskService
                            blocked: panel.popupVisible
                        }
                    }
                }
                ClockButton {
                    id: clockButton
                    taskService: panel.application.taskService
                    targetScreen: panel.screen
                    popupAnchor: clockAnchor
                    otherPopupVisible: panel.otherPopupVisible
                    onPopupClosedByPointer: Qt.callLater(pointerPresence.retainHover)
                }
            }
        }
    }
}
