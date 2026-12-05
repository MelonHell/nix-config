import QtQuick

Rectangle {
    color: "#181c22"

    Image {
        anchors.fill: parent
        source: Qt.resolvedUrl("wallpaper.png")
        fillMode: Image.PreserveAspectCrop
    }
}
