pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import org.kde.plasma.workspace.keyboardlayout as Keyboard
import org.kde.plasma.private.brightnesscontrolplugin as PowerDevil
import Quickshell.Services.UPower
import qs.i18n

Singleton {
    readonly property Keyboard.KeyboardLayout keyboard: Keyboard.KeyboardLayout {}
    readonly property PowerDevil.ScreenBrightnessControl brightness: PowerDevil.ScreenBrightnessControl { isSilent: true }
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) || Mpris.players.values[0]
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi)
    readonly property var connected: Networking.devices.values.find(d => d.connected && d.type !== DeviceType.None)
    readonly property var network: connected?.networks.values.find(n => n.connected)
    readonly property string networkName: network?.name || (connected ? I18n.strings.wiredNetwork : I18n.strings.disconnected)
    readonly property string networkIcon: connected ? (connected.type === DeviceType.Wifi ? "wifi" : "wired") : "offline"
    readonly property var bluetooth: Bluetooth.defaultAdapter
    readonly property var battery: UPower.displayDevice
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNodeAudio audio: sink?.ready ? sink.audio : null
    readonly property list<PwNode> soundOutputs: Pipewire.nodes.values.filter(node => node.isSink && !node.isStream && !!node.audio)
    readonly property int volume: Math.round(Math.max(0, Math.min(100, (audio?.volume ?? 0) * 100)))
    readonly property string volumeIcon: {
        if (!audio || audio.muted) return "volumeMuted"
        if (volume === 0) return "volumeZero"
        if (volume < 34) return "volumeLow"
        if (volume < 67) return "volumeMedium"
        return "volumeHigh"
    }
    PwObjectTracker { objects: SystemStatus.sink ? [SystemStatus.sink] : [] }
    readonly property SystemClock clock: SystemClock { precision: SystemClock.Minutes }
    function setVolume(percent: real) {
        if (audio) audio.volume = Math.max(0, Math.min(100, percent)) / 100
    }
    function toggleMute() {
        if (audio) audio.muted = !audio.muted
    }
    function selectSoundOutput(output: PwNode) {
        if (soundOutputs.includes(output)) Pipewire.preferredDefaultAudioSink = output
    }
    function settings(module: string) { Quickshell.execDetached(["kcmshell6", module]) }
}
