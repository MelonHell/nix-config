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
    anchors { top: true; left: true; right: true }
    // Keep the popup anchor's transparent row inside the layer surface.
    implicitHeight: Theme.metrics.menuBarHeight + 1
    // Maximized windows can reach the bar's resting area in either visibility state.
    exclusiveZone: 0
    color: "transparent"
    contentItem.clip: true
    WlrLayershell.namespace: "dock"
    WlrLayershell.layer: WlrLayer.Top
    // Keep Qt active between native popup windows when hovering across menu headings.
    WlrLayershell.keyboardFocus: appBar.menuSession ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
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
        held: popupController.held
    }
    HoverHandler { id: hover; parent: panel.contentItem; blocking: false }
    // A native popup grab can suppress Enter even when its closing click reaches the bar.
    PointerPresence {
        id: pointerPresence
        width: panel.width
        height: Theme.metrics.menuBarHeight
    }

    StatusPopupController {
        id: popupController
        screen: panel.screen
        panelContent: panel.contentItem
    }

    StatusPopoverAnchor {
        controller: popupController
        id: trayAnchor
        button: tray.overflowButton
    }
    StatusPopoverAnchor {
        controller: popupController
        id: operationsAnchor
        button: operationsButton
    }
    StatusPopoverAnchor {
        controller: popupController
        id: devicesAnchor
        button: devicesButton
    }
    StatusPopoverAnchor {
        controller: popupController
        id: volumeAnchor
        button: volumeButton
    }
    StatusPopoverAnchor {
        controller: popupController
        id: networkAnchor
        button: systemIndicators.networkButton
    }
    StatusPopoverAnchor {
        controller: popupController
        id: captureAnchor
        button: captureButton
    }
    StatusPopoverAnchor {
        controller: popupController
        id: controlAnchor
        button: controlButton
    }
    StatusPopoverAnchor {
        controller: popupController
        id: clockAnchor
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
                popupController: popupController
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
                    layoutVisible: layouts.keyboard.layoutsList.length > 1
                    layoutLabel: currentLayout?.shortName?.toLowerCase() === "us"
                        ? "U.S." : (currentLayout?.displayName?.trim() || currentLayout?.shortName?.trim() || "").toUpperCase()
                    layoutDescription: currentLayout?.longName?.trim() || layoutLabel || I18n.strings.keyboardLayouts
                    layoutAccessibleName: layoutLabel
                        ? I18n.strings.keyboardLayoutAccessible.arg(layoutDescription) : layoutDescription
                    batteryAccessibleName: I18n.strings.batteryAccessible.arg(batteryPercent)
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
                    onNetworkRequested: controlCenter.toggleFrom(networkAnchor, NetworkStatus.detailPage)

                    KeyboardLayoutMenu {
                        id: layouts
                        onAboutToShow: popupController.show(layouts)
                        onOpened: popupController.capture(layouts)
                        onClosed: popupController.hide(layouts)
                        Component.onDestruction: popupController.hide(layouts)
                    }
                    ShellMenu {
                        id: power
                        onAboutToShow: popupController.show(power)
                        onOpened: popupController.capture(power)
                        onClosed: popupController.hide(power)
                        Component.onDestruction: popupController.hide(power)
                        ShellMenuItem { text: I18n.strings.battery.arg(systemIndicators.batteryPercent); enabled: false }
                        ShellMenuItem { text: I18n.strings.powerSettings; onTriggered: SystemStatus.settings("kcm_powerdevilprofilesconfig") }
                    }
                }
                StatusButton { symbol: "search"; text: I18n.strings.search; onClicked: panel.searchRequested() }
                CaptureActivityButton {
                    id: captureButton
                    popupAnchor: captureAnchor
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
                    }
                }
                ClockButton {
                    id: clockButton
                    targetScreen: panel.screen
                    popupAnchor: clockAnchor
                    onPopupClosedByPointer: Qt.callLater(pointerPresence.retainHover)
                }
            }
        }
    }
}
