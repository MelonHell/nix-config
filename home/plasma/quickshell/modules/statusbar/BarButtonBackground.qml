import QtQuick
import qs.design

Rectangle {
    property bool hovered: false
    property bool active: false
    radius: 4
    color: active || hovered ? Theme.colors.barHover : "transparent"
    opacity: active ? 1 : 0.5
}
