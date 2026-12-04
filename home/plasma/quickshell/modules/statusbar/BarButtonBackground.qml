import QtQuick
import qs.design

Rectangle {
    property bool active: false
    radius: 4
    color: active ? Theme.colors.barHover : "transparent"
}
