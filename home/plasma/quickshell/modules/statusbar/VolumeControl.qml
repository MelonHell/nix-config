import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import qs.design
import qs.i18n

RowLayout {
    enabled: !!SystemStatus.audio
    spacing: 8

    LevelSlider {
        Layout.fillWidth: true
        title: enabled ? I18n.strings.volumeLevel.arg(SystemStatus.volume) : I18n.strings.volume
        accessibleName: I18n.strings.volume
        maximum: 100
        stepSize: 1
        value: SystemStatus.volume
        onMoved: value => SystemStatus.setVolume(value)
    }
    Controls.ToolButton {
        id: muteButton
        Layout.alignment: Qt.AlignBottom
        implicitWidth: 22
        implicitHeight: 21
        padding: 0
        Accessible.name: SystemStatus.audio?.muted ? I18n.strings.unmute : I18n.strings.mute
        onClicked: SystemStatus.toggleMute()
        contentItem: Item {
            StatusSymbol {
                anchors.centerIn: parent
                symbol: SystemStatus.volumeIcon
                opacity: muteButton.enabled ? 1 : 0.5
            }
        }
        background: Rectangle {
            radius: 4
            color: muteButton.down || muteButton.hovered ? Theme.colors.barHover : "transparent"
            border.color: muteButton.visualFocus ? Theme.controls.highlight : "transparent"
        }
    }
}
