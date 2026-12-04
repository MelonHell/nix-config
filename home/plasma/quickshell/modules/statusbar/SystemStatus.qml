pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import org.kde.plasma.workspace.keyboardlayout as Keyboard
import org.kde.notificationmanager as Notifications
import org.kde.plasma.private.brightnesscontrolplugin as PowerDevil
import Quickshell.Services.UPower
import qs.i18n

Singleton {
    readonly property Keyboard.KeyboardLayout keyboard: Keyboard.KeyboardLayout {}
    readonly property PowerDevil.ScreenBrightnessControl brightness: PowerDevil.ScreenBrightnessControl { isSilent: true }
    readonly property Notifications.Settings notificationSettings: Notifications.Settings {}
    readonly property Notifications.Notifications history: Notifications.Notifications {
        showNotifications: true
        showJobs: false
        showExpired: true
        showDismissed: true
        limit: 12
    }
    readonly property Notifications.Notifications popups: Notifications.Notifications {
        showNotifications: true
        showJobs: false
        showExpired: false
        showDismissed: false
        showAddedDuringInhibition: false
        blacklistedDesktopEntries: SystemStatus.notificationSettings.popupBlacklistedApplications
        blacklistedNotifyRcNames: SystemStatus.notificationSettings.popupBlacklistedServices
        limit: 3
    }
    Binding {
        target: Notifications.Server
        property: "inhibited"
        value: SystemStatus.quiet || SystemStatus.notificationSettings.notificationsInhibitedByApplication
        when: Notifications.Server.valid
    }
    readonly property bool quiet: notificationSettings.notificationsInhibitedUntil > clock.date
    function toggleQuiet() {
        if (quiet) notificationSettings.notificationsInhibitedUntil = undefined
        else notificationSettings.notificationsInhibitedUntil = new Date(Date.now() + 60 * 60 * 1000)
        notificationSettings.save()
    }
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) || Mpris.players.values[0]
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi)
    readonly property var connected: Networking.devices.values.find(d => d.connected && d.type !== DeviceType.None)
    readonly property var network: connected?.networks.values.find(n => n.connected)
    readonly property string networkName: network?.name || (connected ? I18n.strings.wiredNetwork : I18n.strings.disconnected)
    readonly property string networkIcon: connected ? (connected.type === DeviceType.Wifi ? "wifi" : "wired") : "offline"
    readonly property var bluetooth: Bluetooth.defaultAdapter
    readonly property var battery: UPower.displayDevice
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink?.audio
    PwObjectTracker { objects: SystemStatus.sink ? [SystemStatus.sink] : [] }
    readonly property SystemClock clock: SystemClock { precision: SystemClock.Minutes }
    function settings(module: string) { Quickshell.execDetached(["kcmshell6", module]) }
}
