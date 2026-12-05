import QtQuick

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

    SessionAvatar {
        y: Math.round(progress.parent.height * 0.862) - progress.y - height / 2
        source: progress.avatarSource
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
