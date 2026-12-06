import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import qs.design
import qs.i18n

ColumnLayout {
    id: page

    signal dismissRequested()

    readonly property BluetoothAdapter adapter: SystemStatus.bluetooth
    readonly property bool blocked: adapter?.state === BluetoothAdapterState.Blocked
    readonly property bool powerChanging: adapter?.state === BluetoothAdapterState.Enabling
        || adapter?.state === BluetoothAdapterState.Disabling
    readonly property bool radioOn: adapter?.enabled ?? false
    readonly property list<BluetoothDevice> devices: (radioOn ? adapter.devices.values : [])
        .filter(device => device.paired || device.bonded)
        .sort((a, b) => Number(b.connected) - Number(a.connected) || a.name.localeCompare(b.name))

    property BluetoothDevice pendingDevice: null
    property bool connecting: false
    property string operationName: ""
    property string error: ""

    spacing: 4

    function openSettings() {
        dismissRequested();
        SystemStatus.settings("kcm_bluetooth");
    }

    function changeConnection(device: BluetoothDevice) {
        if (!radioOn || powerChanging || pendingDevice || device.blocked
            || device.state === BluetoothDeviceState.Connecting || device.state === BluetoothDeviceState.Disconnecting)
            return;
        error = "";
        connecting = !device.connected;
        operationName = device.name || device.address;
        pendingDevice = device;
        operationTimeout.restart();
        device.connected = connecting;
    }

    function finishOperation(message: string) {
        operationTimeout.stop();
        pendingDevice = null;
        error = message ? message.arg(operationName) : "";
        operationName = "";
    }

    function checkOperation() {
        const state = pendingDevice?.state;
        if (state === BluetoothDeviceState.Connected)
            finishOperation(connecting ? "" : I18n.strings.disconnectFailed);
        else if (state === BluetoothDeviceState.Disconnected)
            finishOperation(connecting ? I18n.strings.connectFailed : "");
    }

    onAdapterChanged: finishOperation("")
    onRadioOnChanged: {
        if (!radioOn)
            finishOperation("");
    }
    onDevicesChanged: {
        if (radioOn && operationTimeout.running && (!pendingDevice || !devices.includes(pendingDevice)))
            finishOperation(I18n.strings.connectionUnavailable);
    }

    Timer {
        id: operationTimeout
        interval: 30000
        onTriggered: page.finishOperation(page.connecting ? I18n.strings.connectFailed : I18n.strings.disconnectFailed)
    }

    Connections {
        target: page.pendingDevice

        function onStateChanged() {
            page.checkOperation();
        }
    }

    RowLayout {
        Layout.fillWidth: true

        Text {
            Layout.fillWidth: true
            text: I18n.strings.bluetooth
            font.family: Theme.textFont
            font.pixelSize: Theme.metrics.type.body
            font.bold: true
            color: Theme.palette.text.label
        }

        Controls.Switch {
            Accessible.name: I18n.strings.bluetooth
            enabled: !!page.adapter && !page.blocked && !page.powerChanging
            checked: page.radioOn
            onToggled: {
                if (page.adapter)
                    page.adapter.enabled = checked;
            }
        }
    }

    Text {
        Layout.fillWidth: true
        visible: text.length > 0
        text: !page.adapter ? I18n.strings.bluetoothUnavailable
            : page.blocked ? I18n.strings.bluetoothBlocked
            : page.adapter.state === BluetoothAdapterState.Enabling ? I18n.strings.bluetoothTurningOn
            : page.adapter.state === BluetoothAdapterState.Disabling ? I18n.strings.bluetoothTurningOff
            : !page.radioOn ? I18n.strings.bluetoothTurnedOff
            : !page.devices.length ? I18n.strings.bluetoothNoDevices : ""
        font.family: Theme.textFont
        font.pixelSize: Theme.metrics.type.supporting
        color: Theme.palette.text.secondaryLabel
        wrapMode: Text.Wrap
    }

    Repeater {
        model: ScriptModel { values: page.devices }

        ConnectivityRow {
            required property BluetoothDevice modelData

            readonly property bool changing: page.pendingDevice === modelData || modelData.state === BluetoothDeviceState.Connecting
                || modelData.state === BluetoothDeviceState.Disconnecting
            readonly property bool leaving: modelData.state === BluetoothDeviceState.Disconnecting
                || (page.pendingDevice === modelData && !page.connecting)

            text: modelData.name || modelData.address
            connected: modelData.connected
            enabled: page.radioOn && !page.powerChanging && !page.pendingDevice && !changing && !modelData.blocked
            detail: modelData.blocked ? I18n.strings.bluetoothDeviceBlocked
                : changing ? (leaving ? I18n.strings.disconnecting : I18n.strings.connecting)
                : connected ? I18n.strings.connected : I18n.strings.disconnected
            actionLabel: changing || modelData.blocked ? "" : connected ? I18n.strings.disconnectAction : I18n.strings.connectAction
            onClicked: page.changeConnection(modelData)
        }
    }

    Text {
        Layout.fillWidth: true
        visible: text.length > 0
        text: page.error
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        font.family: Theme.textFont
        font.pixelSize: Theme.metrics.type.supporting
        color: Theme.palette.text.label
    }

    ConnectivityRow {
        text: page.adapter ? I18n.strings.bluetoothPairNew : I18n.strings.bluetoothSettings
        onClicked: page.openSettings()
    }
}
