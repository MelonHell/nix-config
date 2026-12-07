import QtQuick
import QtQuick.Layouts
import qs.design
import qs.i18n

StatusPopover {
    id: sound
    preferredWidth: 288

    contentItem: ColumnLayout {
        spacing: 5

        VolumeControl { Layout.fillWidth: true }
        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: 3
            implicitHeight: 1
            color: Theme.palette.state.separator
        }
        SoundDeviceList { Layout.fillWidth: true }
        ShellMenuItem {
            Layout.fillWidth: true
            text: I18n.strings.soundSettings
            highlighted: hovered || visualFocus
            onTriggered: {
                sound.close()
                SystemStatus.settings("kcm_pulseaudio")
            }
        }
    }
}
