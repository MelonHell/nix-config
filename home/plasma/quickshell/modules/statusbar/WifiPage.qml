import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import Quickshell.Networking
import qs.design
import qs.i18n

ColumnLayout {
    id: page

    signal dismissRequested()

    readonly property WifiDevice device: SystemStatus.wifi ?? null
    readonly property bool radioAvailable: !!device && Networking.wifiHardwareEnabled
    readonly property bool radioOn: radioAvailable && Networking.wifiEnabled
    readonly property list<WifiNetwork> networks: (radioOn ? device.networks.values : [])
        .filter(network => network.connected || network.stateChanging || network.signalStrength > 0)
        .sort((a, b) => Number(b.connected) - Number(a.connected)
            || Number(b.known) - Number(a.known) || a.name.localeCompare(b.name))

    property WifiNetwork pendingNetwork: null
    property WifiNetwork passwordNetwork: null
    property bool disconnecting: false
    property bool triedPassword: false
    property string operationName: ""
    property string error: ""
    property WifiDevice scanningDevice: null

    spacing: 4

    function hasPersonalSecurity(network: WifiNetwork): bool {
        return network.security === WifiSecurityType.WpaPsk || network.security === WifiSecurityType.Wpa2Psk
            || network.security === WifiSecurityType.Sae;
    }

    function openSettings() {
        clearPassword();
        dismissRequested();
        SystemStatus.settings("kcm_networkmanagement");
    }

    function updateScanner() {
        const target = radioOn ? device : null;
        if (scanningDevice === target)
            return;
        if (scanningDevice)
            scanningDevice.scannerEnabled = false;
        scanningDevice = target;
        if (scanningDevice)
            startScan();
        else
            scanPeriod.stop();
    }

    function startScan() {
        // The native scanner keeps this device's nearby unsaved networks in the model.
        scanningDevice.scannerEnabled = false;
        scanningDevice.scannerEnabled = true;
        scanPeriod.restart();
    }

    function clearPassword() {
        password.clear();
        passwordNetwork = null;
    }

    function requestPassword(network: WifiNetwork) {
        clearPassword();
        passwordNetwork = network;
        password.forceActiveFocus();
    }

    function pick(network: WifiNetwork) {
        error = "";
        clearPassword();
        if (!radioOn || pendingNetwork || network.stateChanging)
            return;
        if (network.connected || network.known || network.security === WifiSecurityType.Open) {
            startOperation(network, "");
        } else if (hasPersonalSecurity(network)) {
            requestPassword(network);
        } else {
            openSettings();
        }
    }

    function submitPassword() {
        if (radioOn && passwordNetwork && password.text.length > 0)
            startOperation(passwordNetwork, password.text);
    }

    function startOperation(network: WifiNetwork, psk: string) {
        clearPassword();
        error = "";
        disconnecting = network.connected;
        triedPassword = psk.length > 0;
        operationName = network.name;
        pendingNetwork = network;
        operationTimeout.restart();
        if (disconnecting)
            network.disconnect();
        else if (triedPassword)
            network.connectWithPsk(psk);
        else
            network.connect();
    }

    function finishOperation(message: string) {
        operationTimeout.stop();
        pendingNetwork = null;
        error = message ? message.arg(operationName) : "";
        operationName = "";
    }

    function reset() {
        clearPassword();
        finishOperation("");
    }

    function selectedNetworkChanged() {
        if (passwordNetwork && !networks.includes(passwordNetwork))
            clearPassword();
        if (radioOn && operationName && (!pendingNetwork || !device.networks.values.includes(pendingNetwork)))
            finishOperation(I18n.strings.connectionUnavailable);
    }

    Component.onCompleted: updateScanner()
    Component.onDestruction: {
        if (scanningDevice)
            scanningDevice.scannerEnabled = false;
    }
    onRadioOnChanged: {
        if (!radioOn)
            reset();
        updateScanner();
    }
    onDeviceChanged: updateScanner()
    onNetworksChanged: selectedNetworkChanged()

    Timer {
        id: scanPeriod
        interval: 12000
    }

    Timer {
        id: operationTimeout
        interval: 30000
        onTriggered: page.finishOperation(page.disconnecting ? I18n.strings.disconnectFailed : I18n.strings.connectFailed)
    }

    Connections {
        target: page.pendingNetwork

        function onStateChanged() {
            const state = page.pendingNetwork?.state;
            if ((page.disconnecting && state === ConnectionState.Disconnected)
                || (!page.disconnecting && state === ConnectionState.Connected))
                page.finishOperation("");
        }

        function onConnectionFailed(reason) {
            const network = page.pendingNetwork;
            if (page.disconnecting) {
                page.finishOperation(I18n.strings.disconnectFailed);
            } else if (reason === ConnectionFailReason.NoSecrets && page.hasPersonalSecurity(network)) {
                page.finishOperation(page.triedPassword ? I18n.strings.wifiAuthenticationFailed : "");
                page.requestPassword(network);
            } else {
                page.finishOperation(reason === ConnectionFailReason.WifiNetworkLost ? I18n.strings.connectionUnavailable
                    : reason === ConnectionFailReason.WifiAuthTimeout ? I18n.strings.wifiAuthenticationFailed
                    : I18n.strings.connectFailed);
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true

        Text {
            Layout.fillWidth: true
            text: I18n.strings.wifi
            font.family: Theme.textFont
            font.pixelSize: 13
            font.bold: true
            color: Theme.colors.controls.text
        }

        Controls.Switch {
            Accessible.name: I18n.strings.wifi
            enabled: page.radioAvailable
            checked: page.radioOn
            onToggled: Networking.wifiEnabled = checked
        }
    }

    Text {
        Layout.fillWidth: true
        visible: !page.passwordNetwork && text.length > 0
        text: !page.device ? I18n.strings.wifiUnavailable
            : !page.radioAvailable ? I18n.strings.wifiBlocked
            : !page.radioOn ? I18n.strings.wifiTurnedOff
            : !page.networks.length && !scanPeriod.running ? I18n.strings.wifiNoNetworks : ""
        font.family: Theme.textFont
        font.pixelSize: 12
        color: Theme.colors.controls.disabledText
        wrapMode: Text.Wrap
    }

    Repeater {
        model: page.networks

        ConnectivityRow {
            required property WifiNetwork modelData

            readonly property bool changing: page.pendingNetwork === modelData || modelData.stateChanging
            readonly property bool leaving: modelData.state === ConnectionState.Disconnecting
                || (page.pendingNetwork === modelData && page.disconnecting)

            visible: !page.passwordNetwork
            text: modelData.name
            connected: modelData.connected
            enabled: page.radioOn && !page.pendingNetwork && !modelData.stateChanging
            detail: changing ? (leaving ? I18n.strings.disconnecting : I18n.strings.connecting)
                : connected ? I18n.strings.connected
                : modelData.known ? I18n.strings.wifiKnown
                : modelData.security === WifiSecurityType.Open ? I18n.strings.wifiOpen : I18n.strings.wifiSecured
            actionLabel: changing ? "" : connected ? I18n.strings.disconnectAction
                : modelData.known || page.hasPersonalSecurity(modelData) || modelData.security === WifiSecurityType.Open
                    ? I18n.strings.connectAction : I18n.strings.openNetworkSettings
            onClicked: page.pick(modelData)
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        visible: !!page.passwordNetwork
        spacing: 4

        Text {
            Layout.fillWidth: true
            text: I18n.strings.wifiPasswordFor.arg(page.passwordNetwork?.name ?? "")
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.family: Theme.textFont
            font.pixelSize: 12
            color: Theme.colors.controls.text
        }

        Controls.TextField {
            id: password
            Layout.fillWidth: true
            placeholderText: I18n.strings.wifiPassword
            Accessible.name: placeholderText
            echoMode: TextInput.Password
            inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
            selectByMouse: true
            font.family: Theme.textFont
            font.pixelSize: 13
            color: Theme.colors.controls.text
            placeholderTextColor: Theme.colors.controls.disabledText
            background: Rectangle {
                radius: 6
                color: Theme.colors.controls.base
                border.color: password.activeFocus ? Theme.controls.highlight : Theme.colors.menuDivider
            }
            onAccepted: page.submitPassword()
        }

        RowLayout {
            Layout.fillWidth: true

            Controls.Button {
                text: I18n.strings.cancel
                onClicked: page.clearPassword()
            }

            Controls.Button {
                text: I18n.strings.connectAction
                enabled: password.text.length > 0
                onClicked: page.submitPassword()
            }
        }
    }

    Text {
        Layout.fillWidth: true
        visible: text.length > 0
        text: page.error
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        font.family: Theme.textFont
        font.pixelSize: 12
        color: Theme.colors.controls.text
    }

    ConnectivityRow {
        visible: page.radioOn && !page.passwordNetwork
        enabled: !!page.scanningDevice && !scanPeriod.running && !page.pendingNetwork
        text: scanPeriod.running ? I18n.strings.wifiScanning : I18n.strings.wifiScan
        onClicked: page.startScan()
    }

    ConnectivityRow {
        text: I18n.strings.networkSettings
        onClicked: page.openSettings()
    }
}
