import QtQuick
import QtQuick.Controls

Menu {
    palette.window: SessionStyle.colors.menuBackground
    palette.base: SessionStyle.colors.menuBackground
    palette.text: SessionStyle.desktop.windowText
    palette.windowText: SessionStyle.desktop.windowText
    palette.buttonText: SessionStyle.desktop.windowText
    palette.highlight: SessionStyle.desktop.selectionBackground
    palette.highlightedText: SessionStyle.desktop.selectionText

    background: Rectangle {
        implicitWidth: 180
        radius: SessionStyle.metrics.menuRadius
        color: Qt.alpha(SessionStyle.colors.menuBackground, SessionStyle.colors.menuOpacity)
        border.width: 1
        border.color: SessionStyle.colors.menuBorder
    }
}
