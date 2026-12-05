import QtQuick
import Quickshell.Services.SystemTray
import qs.i18n

Row {
    readonly property bool menuVisible: Array.from(children).some(child => child instanceof StatusButton && child.selected)

    Repeater {
        model: SystemTray.items
        StatusButton {
            id: trayButton
            required property SystemTrayItem modelData
            visible: modelData.status !== Status.Passive
            imageSource: modelData.icon
            text: modelData.tooltipTitle || modelData.title || modelData.id
            selected: context.visible
            onClicked: {
                if (modelData.onlyMenu) showMenu()
                else modelData.activate()
            }
            function showMenu() {
                if (modelData.hasMenu) openMenu(context, 0)
            }
            TapHandler {
                acceptedButtons: Qt.RightButton | Qt.MiddleButton
                onTapped: (event, button) => {
                    if (button === Qt.RightButton) trayButton.showMenu()
                    else trayButton.modelData.secondaryActivate()
                }
            }
            WheelHandler {
                onWheel: event => {
                    const horizontal = Math.abs(event.angleDelta.x) > Math.abs(event.angleDelta.y)
                    trayButton.modelData.scroll(horizontal ? event.angleDelta.x : event.angleDelta.y, horizontal)
                    event.accepted = true
                }
            }
            ExportedMenu { id: context; trayHandle: trayButton.modelData.menu }
        }
    }
}
