import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import qs.design
import qs.i18n
import qs.services

ScrollingPopover {
    id: center

    required property StatusPopoverAnchor defaultAnchor
    required property int screenHeight
    property StatusPopoverAnchor opener: defaultAnchor
    property string page: "overview"

    anchorItem: opener
    preferredWidth: 320
    maximumBodyHeight: Math.max(48, Math.min(440, screenHeight - Theme.metrics.menuBarHeight - topPadding - bottomPadding - 8))

    function toggleFrom(anchor: StatusPopoverAnchor, nextPage: string) {
        if (visible && opener === anchor) {
            close()
        } else {
            opener = anchor
            page = nextPage
            open()
        }
    }

    component MediaButton: Controls.ToolButton {
        id: media
        required property string symbol
        implicitWidth: 32
        implicitHeight: 26
        padding: 0
        contentItem: Item {
            StatusSymbol { anchors.centerIn: parent; symbol: media.symbol; opacity: media.enabled ? 1 : 0.4 }
        }
        background: ControlBackground {
            radius: Theme.metrics.controlRadius
            hovered: media.hovered
            pressed: media.down
            focused: media.visualFocus
        }
    }

    onClosed: {
        page = "overview"
        opener = defaultAnchor
    }
    onPageChanged: if (scrollView?.contentItem) scrollView.contentItem.contentY = 0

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
            StatusSymbol { visible: tile.opensPage; symbol: "chevronRight"; opacity: 0.6 }
        }
        background: ControlBackground {
            radius: 7
            color: tile.engaged ? Theme.palette.control.accentFill : Theme.materials.floatingControlFill
            hovered: tile.hovered
            pressed: tile.down
            focused: tile.visualFocus
        }
    }

    RowLayout {
        visible: center.page !== "overview"
        Layout.fillWidth: true
        CapsuleButton {
            round: true
            Accessible.name: I18n.strings.controlCenterBack
            onClicked: center.page = "overview"
            contentItem: Item {
                StatusSymbol { anchors.centerIn: parent; symbol: "chevronLeft" }
            }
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
        active: center.visible
        sourceComponent: center.page === "wifi" ? wifiPage
            : center.page === "network" ? networkPage
            : center.page === "bluetooth" ? bluetoothPage
            : center.page === "sound" ? soundPage : overviewPage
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
                        : !NetworkStatus.wifiAvailable ? I18n.strings.wifiBlockedShort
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
                    detail: KeepAwake.failed ? I18n.strings.keepAwakeFailed
                        : KeepAwake.active ? I18n.strings.onState : I18n.strings.offState
                    engaged: KeepAwake.active
                    onClicked: KeepAwake.toggle(I18n.strings.keepAwake)
                }
            }
            Repeater {
                id: outputs
                model: SystemStatus.brightness.displays
                LevelSlider {
                    id: brightnessSlider
                    required property string displayName
                    required property string label
                    required property int index
                    required property int brightness
                    required property int maxBrightness
                    Layout.fillWidth: true
                    title: I18n.strings.brightness + " · " + label + (outputs.count > 1 ? " " + (index + 1) : "")
                    maximum: maxBrightness
                    value: brightness
                    // Dragging would flood D-Bus and DDC with one call per pixel.
                    property int requested: -1
                    Timer {
                        id: apply
                        interval: 80
                        onTriggered: if (brightnessSlider.requested !== brightnessSlider.brightness)
                            SystemStatus.brightness.setBrightness(brightnessSlider.displayName, brightnessSlider.requested)
                    }
                    onMoved: value => {
                        requested = Math.round(value)
                        if (!apply.running) apply.start()
                    }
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
                    MediaButton { symbol: "mediaPrevious"; Accessible.name: I18n.strings.previousTrack; enabled: !!SystemStatus.player?.canGoPrevious; onClicked: SystemStatus.player.previous() }
                    MediaButton { symbol: SystemStatus.player?.isPlaying ? "mediaPause" : "mediaPlay"; Accessible.name: I18n.strings.playPause; enabled: !!SystemStatus.player?.canTogglePlaying; onClicked: SystemStatus.player.togglePlaying() }
                    MediaButton { symbol: "mediaNext"; Accessible.name: I18n.strings.nextTrack; enabled: !!SystemStatus.player?.canGoNext; onClicked: SystemStatus.player.next() }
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
