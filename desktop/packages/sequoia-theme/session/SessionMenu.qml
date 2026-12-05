import QtQuick
import QtQuick.Controls

Menu {
    palette.window: SessionStyle.palette.surface.menu
    palette.base: SessionStyle.palette.surface.menu
    palette.text: SessionStyle.palette.text.label
    palette.windowText: SessionStyle.palette.text.label
    palette.buttonText: SessionStyle.palette.text.label
    palette.accent: SessionStyle.palette.control.accent
    palette.highlight: SessionStyle.palette.selection.activeBackground
    palette.highlightedText: SessionStyle.palette.selection.foreground

    background: Rectangle {
        implicitWidth: 180
        radius: SessionStyle.metrics.menuRadius
        color: Qt.alpha(SessionStyle.palette.surface.menu, SessionStyle.materials.unblurredPopupOpacity)
        border.width: 1
        border.color: SessionStyle.palette.state.strongBorder
    }
}
