import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import qs.design
import qs.i18n

StatusPopover {
    id: sound
    width: 288

    contentItem: ColumnLayout {
        spacing: 5

        VolumeControl { Layout.fillWidth: true }
        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: 3
            implicitHeight: 1
            color: Theme.colors.menuDivider
        }
        Text {
            text: I18n.strings.soundOutput
            color: Theme.colors.controls.text
            font.family: Theme.textFont
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
        Text {
            visible: SystemStatus.soundOutputs.length === 0
            text: I18n.strings.noSoundOutput
            color: Theme.colors.controls.disabledText
            font.family: Theme.textFont
            font.pixelSize: 13
        }
        Repeater {
            model: SystemStatus.soundOutputs
            Controls.ItemDelegate {
                id: output
                required property PwNode modelData
                readonly property bool current: modelData === SystemStatus.sink
                Layout.fillWidth: true
                leftPadding: 22
                rightPadding: 5
                verticalPadding: 3
                font.family: Theme.textFont
                font.pixelSize: 13
                text: modelData.description || modelData.nickname || modelData.name
                Accessible.role: Accessible.RadioButton
                Accessible.name: text
                Accessible.checkable: true
                Accessible.checked: current
                onClicked: SystemStatus.selectSoundOutput(modelData)
                contentItem: Text {
                    text: output.text
                    font: output.font
                    wrapMode: Text.Wrap
                    color: Theme.colors.controls.text
                }
                background: Rectangle {
                    radius: 4
                    color: output.down || output.hovered || output.visualFocus ? Theme.colors.barHover : "transparent"
                    Text {
                        width: output.leftPadding
                        anchors.verticalCenter: parent.verticalCenter
                        horizontalAlignment: Text.AlignHCenter
                        text: output.current ? "✓" : ""
                        font: output.font
                        color: Theme.colors.controls.text
                    }
                }
            }
        }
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
