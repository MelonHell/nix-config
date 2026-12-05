import QtQuick

Rectangle {
    property alias source: wallpaper.source

    color: "#181c22"

    Image {
        id: wallpaper

        anchors.fill: parent
        source: Qt.resolvedUrl("wallpaper.png")
        fillMode: Image.PreserveAspectCrop
    }
}
