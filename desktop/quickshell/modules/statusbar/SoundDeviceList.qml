import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import qs.design
import qs.i18n
import qs.services

ColumnLayout {
    id: devices
    property bool input: false
    readonly property list<PwNode> nodes: input ? AudioService.soundInputs : AudioService.soundOutputs
    readonly property PwNode activeNode: input ? AudioService.source : AudioService.sink
    spacing: 5

    Text {
        text: devices.input ? I18n.strings.soundInput : I18n.strings.soundOutput
        color: Theme.palette.text.label
        font.family: Theme.textFont
        font.pixelSize: Theme.metrics.type.body
        font.weight: Font.DemiBold
    }
    Text {
        visible: devices.nodes.length === 0
        text: devices.input ? I18n.strings.noSoundInput : I18n.strings.noSoundOutput
        color: Theme.palette.text.secondaryLabel
        font.family: Theme.textFont
        font.pixelSize: Theme.metrics.type.body
    }
    Repeater {
        model: devices.nodes
        Controls.ItemDelegate {
            id: device
            required property PwNode modelData
            readonly property bool current: modelData === devices.activeNode
            Layout.fillWidth: true
            leftPadding: 22
            rightPadding: 5
            verticalPadding: 3
            font.family: Theme.textFont
            font.pixelSize: Theme.metrics.type.body
            text: AudioService.soundDeviceName(modelData)
            Accessible.role: Accessible.RadioButton
            Accessible.name: text
            Accessible.checkable: true
            Accessible.checked: current
            onClicked: {
                if (devices.input) AudioService.selectSoundInput(modelData)
                else AudioService.selectSoundOutput(modelData)
            }
            contentItem: Text {
                text: device.text
                textFormat: Text.PlainText
                font: device.font
                wrapMode: Text.Wrap
                color: Theme.palette.text.label
            }
            background: ControlBackground {
                pressed: device.down
                hovered: device.hovered
                focused: device.visualFocus
                Text {
                    width: device.leftPadding
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: Text.AlignHCenter
                    text: device.current ? "✓" : ""
                    font: device.font
                    color: Theme.palette.text.label
                }
            }
        }
    }
}
