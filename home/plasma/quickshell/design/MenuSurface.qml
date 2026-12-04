import QtQuick
import NewUi.Material

Rectangle {
    radius: 8
    color: Theme.colors.panelTint
    border.color: Theme.colors.menuEdge
    PopupBlur { anchors.fill: parent; radius: parent.radius }
}
