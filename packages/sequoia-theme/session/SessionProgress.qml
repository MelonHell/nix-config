import QtQuick
import org.kde.breeze.components as Breeze

Rectangle {
    id: progress

    property string accountName
    property url avatarSource

    implicitWidth: 160
    implicitHeight: 28
    radius: height / 2
    color: "#40ffffff"
    Accessible.name: qsTr("Starting session")
    Accessible.role: Accessible.ProgressBar

    Breeze.UserDelegate {
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(progress.parent.height * 0.862) - progress.y - faceSize / 2
        width: Math.max(faceSize + 32, progress.width)
        height: faceSize + 30
        faceSize: 56
        fontSize: 10
        constrainText: false
        avatarPath: progress.avatarSource
        iconSource: "user-identity"
        Accessible.name: progress.accountName
        visible: progress.accountName.length > 0
    }

    Rectangle {
        id: track

        anchors.centerIn: parent
        width: parent.width - 26
        height: 2
        radius: 1
        color: "#55ffffff"

        Rectangle {
            width: 32
            height: parent.height
            radius: 1
            color: "#d9ffffff"

            SequentialAnimation on x {
                running: progress.visible
                loops: Animation.Infinite
                NumberAnimation { from: 0; to: track.width - 32; duration: 750; easing.type: Easing.InOutQuad }
                NumberAnimation { from: track.width - 32; to: 0; duration: 750; easing.type: Easing.InOutQuad }
            }
        }
    }
}
