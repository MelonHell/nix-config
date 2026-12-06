import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import qs.design
import qs.i18n
import qs.services

StatusPopover {
    id: center

    required property StatusPopoverAnchor defaultAnchor
    required property int screenHeight
    property StatusPopoverAnchor opener: defaultAnchor
    property string page: "overview"

    anchorItem: opener
    preferredWidth: 320
    height: Math.min(pages.implicitHeight, Math.max(48, Math.min(440,
        screenHeight - Theme.metrics.menuBarHeight - topPadding - bottomPadding - 8))) + topPadding + bottomPadding
    closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutsideParent

    function toggleFrom(anchor: StatusPopoverAnchor, nextPage: string) {
        if (visible && opener === anchor) {
            close()
        } else {
            opener = anchor
            page = nextPage
            open()
        }
    }

    onClosed: {
        page = "overview"
        opener = defaultAnchor
    }
    onPageChanged: if (scroll?.contentItem) scroll.contentItem.contentY = 0

    component Tile: Controls.Button {
        id: tile
        required property string detail
        property bool opensPage
        property bool engaged
        Layout.fillWidth: true
        implicitHeight: 50
        horizontalPadding: 10
        Accessible.name: text
        Accessible.description: detail

        contentItem: RowLayout {
            spacing: 4
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                ShellText {
                    Layout.fillWidth: true
                    text: tile.text
                    color: tile.engaged ? Theme.palette.selection.foreground : Theme.palette.text.label
                    font.bold: true
                    elide: Text.ElideRight
                }
                ShellText {
                    Layout.fillWidth: true
                    text: tile.detail
                    color: tile.engaged ? Theme.palette.selection.foreground : Theme.palette.text.secondaryLabel
                    role: ShellText.Supporting
                    elide: Text.ElideRight
                }
            }
            Text {
                visible: tile.opensPage
                text: "›"
                color: Theme.palette.text.secondaryLabel
                font.pixelSize: 17
            }
        }
        background: ControlBackground {
            radius: 7
            color: tile.engaged ? Theme.palette.control.accentFill : Theme.materials.floatingControlFill
            hovered: tile.hovered
            pressed: tile.down
            focused: tile.visualFocus
        }
    }

    contentItem: Controls.ScrollView {
        id: scroll
        clip: true
        contentWidth: availableWidth
        Controls.ScrollBar.horizontal.policy: Controls.ScrollBar.AlwaysOff

        ColumnLayout {
            id: pages
            width: scroll.availableWidth
            spacing: 7

            RowLayout {
                visible: center.page !== "overview"
                Layout.fillWidth: true
                CapsuleButton {
                    round: true
                    text: "‹"
                    Accessible.name: I18n.strings.controlCenterBack
                    onClicked: center.page = "overview"
                }
                Controls.Label {
                    text: center.page === "sound" ? I18n.strings.controlCenterSound
                        : center.page === "bluetooth" ? I18n.strings.bluetooth
                        : center.page === "wifi" ? I18n.strings.wifi : I18n.strings.network
                    font.weight: Font.DemiBold
                }
            }
            Loader {
                Layout.fillWidth: true
                active: center.page === "overview" || center.visible
                sourceComponent: center.page === "wifi" ? wifiPage
                    : center.page === "network" ? networkPage
                    : center.page === "bluetooth" ? bluetoothPage
                    : center.page === "sound" ? soundPage : overviewPage
            }
        }
    }

    Component { id: wifiPage; WifiPage { onDismissRequested: center.close() } }
    Component {
        id: networkPage
        NetworkPage {
            onWifiRequested: center.page = "wifi"
            onDismissRequested: center.close()
        }
    }
    Component { id: bluetoothPage; BluetoothPage { onDismissRequested: center.close() } }
    Component { id: soundPage; SoundPage {} }

    Component {
        id: overviewPage
        ColumnLayout {
            spacing: 7
            RowLayout {
                Layout.fillWidth: true
                Tile {
                    text: NetworkStatus.networkIcon === "wired" ? I18n.strings.wiredNetwork
                        : NetworkStatus.wifi ? I18n.strings.wifi : I18n.strings.network
                    detail: NetworkStatus.detailPage === "network" ? NetworkStatus.networkName
                        : !NetworkStatus.wifiAvailable ? I18n.strings.wifiBlocked
                        : !NetworkStatus.wifiOn ? I18n.strings.offState
                        : NetworkStatus.wifiNetwork?.name || I18n.strings.disconnected
                    opensPage: true
                    onClicked: center.page = NetworkStatus.detailPage
                }
                Tile {
                    visible: !!BluetoothService.adapter
                    text: I18n.strings.bluetooth
                    detail: BluetoothService.radioOn
                        ? (BluetoothService.devices.find(device => device.connected)?.name || I18n.strings.onState)
                        : I18n.strings.offState
                    opensPage: true
                    onClicked: center.page = "bluetooth"
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Tile {
                    text: I18n.strings.focusMode
                    detail: NotificationService.quiet ? I18n.strings.quietHour : I18n.strings.offState
                    engaged: NotificationService.quiet
                    onClicked: NotificationService.toggleQuiet()
                }
                Tile {
                    text: I18n.strings.keepAwake
                    detail: KeepAwake.pending ? I18n.strings.keepAwakeChanging
                        : KeepAwake.failed ? I18n.strings.keepAwakeFailed
                        : KeepAwake.active ? I18n.strings.onState : I18n.strings.offState
                    engaged: KeepAwake.active
                    enabled: !KeepAwake.pending
                    onClicked: KeepAwake.toggle()
                }
            }
            Repeater {
                id: outputs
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
            }
            VolumeControl { Layout.fillWidth: true }
            Tile {
                text: I18n.strings.controlCenterSound
                detail: AudioService.soundOutputName
                opensPage: true
                onClicked: center.page = "sound"
            }
            ColumnLayout {
                visible: !!SystemStatus.player
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: [SystemStatus.player?.trackTitle, SystemStatus.player?.trackArtist].filter(Boolean).join(" · ") || SystemStatus.player?.identity || ""
                    color: Theme.palette.text.label
                    font.family: Theme.textFont
                    font.pixelSize: Theme.metrics.type.body
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }
                RowLayout {
                    Controls.ToolButton { text: "⏮"; Accessible.name: I18n.strings.previousTrack; enabled: !!SystemStatus.player?.canGoPrevious; onClicked: SystemStatus.player.previous() }
                    Controls.ToolButton { text: SystemStatus.player?.isPlaying ? "Ⅱ" : "⏵"; Accessible.name: I18n.strings.playPause; enabled: !!SystemStatus.player?.canTogglePlaying; onClicked: SystemStatus.player.togglePlaying() }
                    Controls.ToolButton { text: "⏭"; Accessible.name: I18n.strings.nextTrack; enabled: !!SystemStatus.player?.canGoNext; onClicked: SystemStatus.player.next() }
                }
            }
            ShellMenuItem {
                Layout.fillWidth: true
                text: I18n.strings.displaySettings
                highlighted: hovered || visualFocus
                onTriggered: { center.close(); SystemStatus.settings("kcm_kscreen") }
            }
            ShellMenuItem {
                Layout.fillWidth: true
                text: I18n.strings.soundSettings
                highlighted: hovered || visualFocus
                onTriggered: { center.close(); SystemStatus.settings("kcm_pulseaudio") }
            }
        }
    }
}
