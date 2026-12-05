import QtQuick

Rectangle {
    color: SessionStyle.colors.backdrop

    Image {
        anchors.fill: parent
        source: Qt.resolvedUrl("wallpaper.png")
        fillMode: Image.PreserveAspectCrop
    }
}
