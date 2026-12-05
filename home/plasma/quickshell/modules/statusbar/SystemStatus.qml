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
    readonly property PwNode source: isSoundInput(Pipewire.defaultAudioSource) ? Pipewire.defaultAudioSource : null
    readonly property PwNodeAudio inputAudio: source?.ready ? source.audio : null
    readonly property list<PwNode> soundInputs: Pipewire.nodes.values.filter(node => isSoundInput(node))
    readonly property string soundOutputName: soundDeviceName(sink) || I18n.strings.noSoundOutput
    readonly property int volume: Math.round(volumePercent((audio?.volume ?? 0) * 100))
    readonly property int inputVolume: Math.round(volumePercent((inputAudio?.volume ?? 0) * 100))
    readonly property string volumeIcon: {
        if (!audio || audio.muted) return "volumeMuted"
        if (volume === 0) return "volumeZero"
        if (volume < 34) return "volumeLow"
        if (volume < 67) return "volumeMedium"
        return "volumeHigh"
    }
    PwObjectTracker { objects: SystemStatus.sink ? [SystemStatus.sink] : [] }
    PwObjectTracker { objects: SystemStatus.source ? [SystemStatus.source] : [] }
    readonly property SystemClock clock: SystemClock { precision: SystemClock.Minutes }
    function isSoundInput(node: PwNode): bool {
        // PipeWire exposes sink monitors as output ports of the sink. Also exclude named monitor sources.
        return !!node?.audio && !node.isSink && !node.isStream && !node.name.endsWith(".monitor")
    }
    function soundDeviceName(node: PwNode): string {
        return node?.description || node?.nickname || node?.name || ""
    }
    function volumePercent(percent: real): real {
        return Math.max(0, Math.min(100, percent))
    }
    function setVolume(percent: real) {
        if (audio) audio.volume = volumePercent(percent) / 100
    }
    function toggleMute() {
        if (audio) audio.muted = !audio.muted
    }
    function setInputVolume(percent: real) {
        if (inputAudio) inputAudio.volume = volumePercent(percent) / 100
    }
    function toggleInputMute() {
        if (inputAudio) inputAudio.muted = !inputAudio.muted
    }
    function selectSoundOutput(output: PwNode) {
        if (soundOutputs.includes(output)) Pipewire.preferredDefaultAudioSink = output
    }
    function selectSoundInput(input: PwNode) {
        if (soundInputs.includes(input)) Pipewire.preferredDefaultAudioSource = input
    }
    function settings(module: string) { Quickshell.execDetached(["kcmshell6", module]) }
}
