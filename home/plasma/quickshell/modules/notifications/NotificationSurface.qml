import qs.design

PopupSurface {
    property bool hovered
    property bool keyboardFocus

    radius: Theme.metrics.notificationCardRadius
    border.color: keyboardFocus ? Theme.controls.highlight
        : hovered ? Theme.colors.menuEdge : Theme.colors.notificationStroke
}
