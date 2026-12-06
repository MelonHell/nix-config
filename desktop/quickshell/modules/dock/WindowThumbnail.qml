import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.pipewire as PipeWire
import org.kde.taskmanager as TaskManager

Item {
    id: thumbnail
    required property string uuid
    required property var icon
    property bool emblem: false
    // Every stream is a running screencast in KWin; keep one only while its picture can be seen.
    property bool live: true

    TaskManager.ScreencastingRequest {
        id: stream
        uuid: thumbnail.live ? thumbnail.uuid.replace(/[{}]/g, "") : ""
    }
    PipeWire.PipeWireSourceItem {
        id: picture
        anchors.fill: parent
        objectSerial: stream.objectSerial
    }
    Kirigami.Icon {
        visible: !picture.ready || thumbnail.emblem
        width: picture.ready ? parent.width * 0.46 : (thumbnail.emblem ? parent.width : Math.min(46, parent.width))
        height: width
        roundToIconSize: !thumbnail.emblem
        x: picture.ready ? parent.width - width : (parent.width - width) / 2
        y: picture.ready ? parent.height - height : (parent.height - height) / 2
        source: thumbnail.icon
    }
}
