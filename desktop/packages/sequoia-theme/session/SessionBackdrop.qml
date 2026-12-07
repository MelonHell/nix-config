import QtQuick

Rectangle {
    color: SessionStyle.colors.backdrop

    Image {
        anchors.fill: parent
        source: Qt.resolvedUrl("wallpaper.png")
        fillMode: Image.PreserveAspectCrop
        // The artwork is 6144x3456; decode it at the screen size, wide enough to cover a 16:9 crop.
        asynchronous: true
        sourceSize.width: Math.max(width, height * 16 / 9) * Screen.devicePixelRatio
    }
}
