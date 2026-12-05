import QtQuick
import NewUi.Material

Rectangle {
    property alias popupOnly: blur.popupOnly
    radius: Theme.metrics.menuRadius
    color: Theme.colors.panelTint
    border.color: Theme.colors.menuEdge
    PopupBlur { id: blur; anchors.fill: parent; radius: parent.radius }
}
