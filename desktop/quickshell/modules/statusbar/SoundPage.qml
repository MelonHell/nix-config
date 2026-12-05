import QtQuick
import QtQuick.Layouts
import qs.design

ColumnLayout {
    spacing: 8

    SoundDeviceList { Layout.fillWidth: true }
    VolumeControl { Layout.fillWidth: true }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: Theme.palette.state.separator
    }

    SoundDeviceList {
        Layout.fillWidth: true
        input: true
    }
    VolumeControl {
        Layout.fillWidth: true
        input: true
    }
}
