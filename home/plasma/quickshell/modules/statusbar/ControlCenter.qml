import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import Quickshell.Networking
import qs.design
import qs.i18n
import qs.services

StatusPopover {
    id: center
    width: 304
    component Tile: Controls.Button {
        id: tile
        required property string detail
        Layout.fillWidth: true
        implicitHeight: 50
        horizontalPadding: 10
        Accessible.name: text + ", " + detail
        contentItem: Column {
            spacing: 2
            Text { text: tile.text; color: Theme.colors.controls.text; font.family: Theme.textFont; font.pixelSize: 13; font.bold: true }
            Text { text: tile.detail; color: Theme.colors.controls.disabledText; font.family: Theme.textFont; font.pixelSize: 12 }
        }
        background: Rectangle { radius: 7; color: tile.hovered || tile.down ? Theme.colors.barHover : Theme.colors.menuDivider }
    }
    contentItem: ColumnLayout {
        spacing: 7
        RowLayout {
            Layout.fillWidth: true
            Tile {
                text: SystemStatus.wifi ? I18n.strings.wifi : I18n.strings.network
                detail: SystemStatus.networkName
                onClicked: {
                    if (SystemStatus.wifi) Networking.wifiEnabled = !Networking.wifiEnabled
                    else { center.close(); SystemStatus.settings("kcm_network") }
                }
            }
            Tile {
                visible: !!SystemStatus.bluetooth
                text: I18n.strings.bluetooth
                detail: SystemStatus.bluetooth?.enabled ? I18n.strings.onState : I18n.strings.offState
                onClicked: SystemStatus.bluetooth.enabled = !SystemStatus.bluetooth.enabled
            }
        }
        Tile {
            text: I18n.strings.focusMode
            detail: NotificationService.quiet ? I18n.strings.quietHour : I18n.strings.offState
            onClicked: NotificationService.toggleQuiet()
        }
        Repeater {
            model: SystemStatus.brightness.displays
            LevelSlider {
                required property string displayName
                required property string label
                required property int index
                required property int brightness
                required property int maxBrightness
                Layout.fillWidth: true
                title: I18n.strings.brightness + " · " + label + (outputs.count > 1 ? " " + (index + 1) : "")
                maximum: maxBrightness
                value: brightness
                onMoved: value => SystemStatus.brightness.setBrightness(displayName, Math.round(value))
            }
            id: outputs
        }
        RowLayout {
            Layout.fillWidth: true
            LevelSlider {
                Layout.fillWidth: true
                title: I18n.strings.volume
                enabled: !!SystemStatus.audio
                value: SystemStatus.audio?.volume ?? 0
                onMoved: value => SystemStatus.audio.volume = value
            }
            Controls.ToolButton {
                text: SystemStatus.audio?.muted ? "♩" : "♪"
                Accessible.name: SystemStatus.audio?.muted ? I18n.strings.unmute : I18n.strings.mute
                enabled: !!SystemStatus.audio
                onClicked: SystemStatus.audio.muted = !SystemStatus.audio.muted
            }
        }
        ColumnLayout {
            visible: !!SystemStatus.player
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: [SystemStatus.player?.trackTitle, SystemStatus.player?.trackArtist].filter(Boolean).join(" · ") || SystemStatus.player?.identity || ""
                color: Theme.colors.controls.text
                font.family: Theme.textFont
                font.pixelSize: 13
                elide: Text.ElideRight
            }
            RowLayout {
                Controls.ToolButton { text: "⏮"; Accessible.name: I18n.strings.previousTrack; enabled: !!SystemStatus.player?.canGoPrevious; onClicked: SystemStatus.player.previous() }
                Controls.ToolButton { text: SystemStatus.player?.isPlaying ? "Ⅱ" : "▶"; Accessible.name: I18n.strings.playPause; enabled: !!SystemStatus.player?.canTogglePlaying; onClicked: SystemStatus.player.togglePlaying() }
                Controls.ToolButton { text: "⏭"; Accessible.name: I18n.strings.nextTrack; enabled: !!SystemStatus.player?.canGoNext; onClicked: SystemStatus.player.next() }
            }
        }
        ShellMenuItem { Layout.fillWidth: true; text: I18n.strings.displaySettings; onTriggered: { center.close(); SystemStatus.settings("kcm_kscreen") } }
        ShellMenuItem { Layout.fillWidth: true; text: I18n.strings.soundSettings; onTriggered: { center.close(); SystemStatus.settings("kcm_pulseaudio") } }
    }
}
