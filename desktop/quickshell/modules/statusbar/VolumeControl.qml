import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import qs.design
import qs.i18n
import qs.services

RowLayout {
    id: control
    property bool input: false
    readonly property PwNodeAudio audio: input ? AudioService.inputAudio : AudioService.audio
    readonly property int percent: input ? AudioService.inputVolume : AudioService.volume
    readonly property string label: input ? I18n.strings.inputVolume : I18n.strings.volume
    enabled: !!audio
    spacing: 8

    LevelSlider {
        Layout.fillWidth: true
        title: enabled ? (control.input ? I18n.strings.inputVolumeLevel : I18n.strings.volumeLevel).arg(control.percent) : control.label
        accessibleName: control.label
        maximum: 100
        stepSize: 1
        value: control.percent
        onMoved: value => {
            if (control.input) AudioService.setInputVolume(value)
            else AudioService.setVolume(value)
        }
    }
    Controls.ToolButton {
        id: muteButton
        Layout.alignment: Qt.AlignBottom
        implicitWidth: 22
        implicitHeight: 21
        padding: 0
        Accessible.name: control.input
            ? (control.audio?.muted ? I18n.strings.unmuteMicrophone : I18n.strings.muteMicrophone)
            : (control.audio?.muted ? I18n.strings.unmute : I18n.strings.mute)
        onClicked: {
            if (control.input) AudioService.toggleInputMute()
            else AudioService.toggleMute()
        }
        contentItem: Item {
            StatusSymbol {
                anchors.centerIn: parent
                symbol: control.input ? (control.audio?.muted ? "microphoneMuted" : "microphone") : AudioService.volumeIcon
                opacity: muteButton.enabled ? 1 : 0.5
            }
        }
        background: Rectangle {
            radius: Theme.metrics.controlRadius
            color: muteButton.down || muteButton.hovered ? Theme.colors.controlHighlight : "transparent"
            border.color: muteButton.visualFocus ? Theme.controls.highlight : "transparent"
        }
    }
}
