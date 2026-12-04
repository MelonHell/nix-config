import QtQuick
import NewUi.Material
import qs.design

Rectangle {
    id: surface
    property bool hovered
    property bool keyboardFocus
    property bool layerWindow

    radius: Theme.notificationCardRadius
    color: Theme.colors.panelTint
    border.color: keyboardFocus ? Theme.colors.controls.highlight
        : hovered ? Theme.colors.menuEdge : Theme.colors.notificationStroke

    PopupBlur {
        anchors.fill: parent
        radius: surface.radius
        popupOnly: !surface.layerWindow
    }
}
