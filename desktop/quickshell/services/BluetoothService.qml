pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.i18n

Singleton {
    id: service

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter || null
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
            finishOperation(pendingDevice ? I18n.strings.connectionUnavailable : "");
    }
    onDevicesChanged: {
        if (radioOn && operationTimeout.running && (!pendingDevice || !devices.includes(pendingDevice)))
            finishOperation(I18n.strings.connectionUnavailable);
    }

    Timer {
        id: operationTimeout
        interval: 30000
        onTriggered: service.finishOperation(service.connecting ? I18n.strings.connectFailed : I18n.strings.disconnectFailed)
    }

    Connections {
        target: service.pendingDevice

        function onStateChanged() {
            service.checkOperation();
        }
    }

}
