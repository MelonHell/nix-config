import QtQuick
import org.kde.kirigami as Kirigami

Kirigami.Avatar {
    anchors.horizontalCenter: parent.horizontalCenter
    width: 56
    height: width
    padding: 0
    background: null
    sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
    icon.name: "user-identity"
    color: "white"
}
