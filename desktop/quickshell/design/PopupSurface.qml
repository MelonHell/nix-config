import QtQuick
import NewUi.Material

Rectangle {
    property alias popupOnly: blur.popupOnly
    radius: Theme.metrics.menuRadius
    color: Qt.alpha(Theme.palette.surface.popover, Theme.materials.glassTintOpacity)
    border.color: Theme.palette.state.strongBorder
    PopupBlur { id: blur; anchors.fill: parent; radius: parent.radius }
}
