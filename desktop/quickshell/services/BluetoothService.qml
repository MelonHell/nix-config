pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth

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
    // A code (connectFailed, disconnectFailed, ...); I18n.operationError turns it into text.
    property string error: ""
    property string errorSubject: ""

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

    function finishOperation(code: string) {
        operationTimeout.stop();
        pendingDevice = null;
        error = code;
        errorSubject = code ? operationName : "";
        operationName = "";
    }

    function checkOperation() {
        const state = pendingDevice?.state;
        if (state === BluetoothDeviceState.Connected)
            finishOperation(connecting ? "" : "disconnectFailed");
        else if (state === BluetoothDeviceState.Disconnected)
            finishOperation(connecting ? "connectFailed" : "");
    }

    onAdapterChanged: finishOperation("")
    onRadioOnChanged: {
        if (!radioOn)
            finishOperation(pendingDevice ? "connectionUnavailable" : "");
    }
    onDevicesChanged: {
        if (radioOn && operationTimeout.running && (!pendingDevice || !devices.includes(pendingDevice)))
            finishOperation("connectionUnavailable");
    }

    Timer {
        id: operationTimeout
        interval: 30000
        onTriggered: service.finishOperation(service.connecting ? "connectFailed" : "disconnectFailed")
    }

    Connections {
        target: service.pendingDevice

        function onStateChanged() {
            service.checkOperation();
        }
    }

}
