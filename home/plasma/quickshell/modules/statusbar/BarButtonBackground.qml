import QtQuick
import qs.design

Rectangle {
    property bool hovered: false
    property bool active: false
    radius: 4
    color: active ? Theme.colors.barHover : "transparent"
    border.width: 1
    border.color: hovered ? Theme.colors.barHover : "transparent"
}
