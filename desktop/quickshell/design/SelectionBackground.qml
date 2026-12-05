import QtQuick

Rectangle {
    required property bool highlighted
    color: highlighted ? Theme.colors.selection : "transparent"
}
