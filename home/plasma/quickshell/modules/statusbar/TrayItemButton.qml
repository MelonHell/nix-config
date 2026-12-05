import QtQuick
import QtQuick.Controls.Basic as Controls
import Quickshell
import Quickshell.Services.SystemTray

StatusButton {
    id: button
    required property SystemTrayItem modelData
    property ExportedMenu contextMenu
    signal menuRequested()
    imageSource: modelData?.icon || Quickshell.iconPath("application-x-executable")
    text: modelData?.tooltipTitle || modelData?.title || modelData?.id || ""
    selected: contextMenu?.visible ?? false
    activeFocusOnTab: true
    background: BarButtonBackground { active: button.selected || button.visualFocus }
    Controls.ToolTip {
        id: toolTip
        parent: button
        visible: button.hovered && !button.selected && text.length > 0
        delay: 500
        text: button.text
        contentItem: Text {
            text: toolTip.text
            textFormat: Text.PlainText
            font: toolTip.font
            color: toolTip.palette.toolTipText
            wrapMode: Text.Wrap
        }
    }

    function activateItem() {
        if (modelData?.onlyMenu) showMenu()
        else modelData?.activate()
    }

    function showMenu() {
        if (!modelData?.hasMenu) return
        if (contextMenu) contextMenu.popupBelow(button, 0)
        else menuRequested()
    }

    onClicked: activateItem()
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Menu || (event.key === Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier))) {
            showMenu()
            event.accepted = true
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            activateItem()
            event.accepted = true
        }
    }
    TapHandler {
        acceptedButtons: Qt.RightButton | Qt.MiddleButton
        onTapped: (event, mouseButton) => {
            if (mouseButton === Qt.RightButton) button.showMenu()
            else button.modelData?.secondaryActivate()
        }
    }
    WheelHandler {
        onWheel: event => {
            const horizontal = Math.abs(event.angleDelta.x) > Math.abs(event.angleDelta.y)
            button.modelData?.scroll(horizontal ? event.angleDelta.x : event.angleDelta.y, horizontal)
            event.accepted = true
        }
    }
}
