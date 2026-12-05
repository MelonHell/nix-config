pragma Singleton
import QtQuick
import NewUi.Launcher
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.Mpris
import org.kde.plasma.workspace.keyboardlayout as Keyboard
import org.kde.plasma.private.brightnesscontrolplugin as PowerDevil
import Quickshell.Services.UPower

Singleton {
    readonly property Keyboard.KeyboardLayout keyboard: Keyboard.KeyboardLayout {}
    readonly property PowerDevil.ScreenBrightnessControl brightness: PowerDevil.ScreenBrightnessControl { isSilent: true }
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) || Mpris.players.values[0]
    readonly property BluetoothAdapter bluetooth: Bluetooth.defaultAdapter || null
    readonly property var battery: UPower.displayDevice
    readonly property SystemClock clock: SystemClock { precision: SystemClock.Minutes }

    function settings(module: string) { ApplicationLauncher.run("kcmshell6", [module]) }
}
