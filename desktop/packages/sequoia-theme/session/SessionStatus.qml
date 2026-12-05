import QtQuick
import org.kde.plasma.networkmanagement as Network
import org.kde.plasma.private.battery as Power

StatusIndicators {
    readonly property var signalMatch: /network-wireless-(?:connected-)?(\d+)(?:-locked)?$/.exec(connection.connectionIcon)

    foreground: SessionStyle.colors.foreground
    highlight: SessionStyle.colors.statusHighlight
    textFont: SessionStyle.fonts.text
    metrics: SessionStyle.metrics
    buttonHeight: metrics.menuBarHeight
    spacing: SessionStyle.layout.statusSpacing
    batteryPercent: batteryModel.hasInternalBatteries && batteryModel.hasCumulative ? batteryModel.percent : -1
    batteryInteractive: false
    networkInteractive: false
    networkKind: wireless.wifiSSID.length ? "wifi" : (connection.connectionIcon === "network-wired-activated" ? "wired" : "")
    networkLabel: networkKind === "wifi" ? qsTr("Wi-Fi connected") : qsTr("Ethernet connected")
    networkLevel: signalMatch ? Math.ceil(Number(signalMatch[1]) / 25) : -1
    visible: layoutLabel.length > 0 || batteryPercent >= 0 || networkKind.length > 0 || powerVisible

    Power.BatteryControlModel { id: batteryModel }
    Network.WirelessStatus { id: wireless }
    Network.ConnectionIcon { id: connection }
}
