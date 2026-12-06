pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Networking
import qs.i18n

Singleton {
    id: status

    readonly property WifiDevice wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property bool wifiAvailable: !!wifi && !!Networking.wifiHardwareEnabled
    readonly property bool wifiOn: wifiAvailable && !!Networking.wifiEnabled
    readonly property WifiNetwork wifiNetwork: wifi ? wifi.networks.values.find(n => n.connected) || null : null
    readonly property bool wifiScanning: scanPeriod.running
    readonly property var connected: Networking.devices.values.find(d => d.connected && d.type !== DeviceType.None)
    readonly property var network: connected?.networks.values.find(n => n.connected)
    readonly property string networkName: network?.name || (networkIcon === "wifi" ? I18n.strings.wifi
        : networkIcon === "wired" ? I18n.strings.wiredNetwork : I18n.strings.disconnected)
    readonly property string networkIcon: connected ? (connected.type === DeviceType.Wifi ? "wifi" : "wired") : "offline"

    function openWifiPage() {
        scanner.pages++;
    }
    function closeWifiPage() {
        scanner.pages--;
    }
    function scanWifi() {
        const device = scanner.device;
        if (!device || scanPeriod.running)
            return;

        // Restart the native scanner. It rate-limits scan requests and shows nearby unsaved networks while enabled.
        device.scannerEnabled = false;
        device.scannerEnabled = true;
        scanPeriod.restart();
    }

    QtObject {
        id: scanner
        property int pages: 0
        readonly property WifiDevice target: pages > 0 && status.wifiOn ? status.wifi : null
        property WifiDevice device: null

        onTargetChanged: {
            if (device)
                device.scannerEnabled = false;
            device = target;
            scanPeriod.stop();
            if (device) {
                device.scannerEnabled = true;
                scanPeriod.restart();
            }
        }
    }

    // Quickshell exposes no scan-finished signal; NetworkManager normally completes a scan within a few seconds.
    Timer {
        id: scanPeriod
        interval: 5000
    }
}
