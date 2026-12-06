import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking
import qs.design
import qs.i18n
import qs.services

ColumnLayout {
    id: page

    signal dismissRequested()

    readonly property WifiDevice device: NetworkStatus.wifi
    readonly property bool radioAvailable: NetworkStatus.wifiAvailable
    readonly property bool radioOn: NetworkStatus.wifiOn
    readonly property list<WifiNetwork> networks: (radioOn ? device.networks.values : [])
        .filter(network => network.connected || network.stateChanging || network.signalStrength > 0)
        .sort((a, b) => Number(b.connected) - Number(a.connected)
            || Number(b.known) - Number(a.known) || a.name.localeCompare(b.name))
    readonly property string statusMessage: !device ? I18n.strings.wifiUnavailable
        : !radioAvailable ? I18n.strings.wifiBlocked
        : !radioOn ? I18n.strings.wifiTurnedOff
        : !networks.length && !NetworkStatus.wifiScanning ? I18n.strings.wifiNoNetworks : ""

    property WifiNetwork pendingNetwork: null
    property WifiNetwork passwordNetwork: null
    property WifiNetwork confirmNetwork: null
    property bool disconnecting: false
    property bool triedPassword: false
    property string operationName: ""
    property string error: ""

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

    function clearPassword() {
        password?.clear();
        passwordNetwork = null;
    }

    function requestPassword(network: WifiNetwork) {
        clearPassword();
        passwordNetwork = network;
        password.forceActiveFocus();
    }

    function pick(network: WifiNetwork) {
        if (!radioOn || pendingNetwork || network.stateChanging)
            return;
        error = "";
        clearPassword();
        // A stray click on the connected network must not drop the link.
        if (network.connected && confirmNetwork !== network) {
            confirmNetwork = network;
            confirmTimeout.restart();
            return;
        }
        confirmNetwork = null;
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
        if (!radioOn || pendingNetwork || !network || network.stateChanging || !networks.includes(network))
            return;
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
        if (radioOn && operationTimeout.running && (!pendingNetwork || !device?.networks.values.includes(pendingNetwork)))
            finishOperation(I18n.strings.connectionUnavailable);
    }

    Component.onCompleted: NetworkStatus.openWifiPage()
    Component.onDestruction: NetworkStatus.closeWifiPage()
    onRadioOnChanged: if (!radioOn) Qt.callLater(reset)
    onDeviceChanged: Qt.callLater(reset)
    // Restarting the scanner briefly removes unsaved networks from the native model.
    onNetworksChanged: Qt.callLater(selectedNetworkChanged)

    Timer {
        id: confirmTimeout
        interval: 4000
        onTriggered: page.confirmNetwork = null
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
            if (!network) {
                return;
            } else if (page.disconnecting) {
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
            font.pixelSize: Theme.metrics.type.body
            font.bold: true
            color: Theme.palette.text.label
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
        visible: !page.passwordNetwork && page.statusMessage.length > 0
        text: page.statusMessage
        font.family: Theme.textFont
        font.pixelSize: Theme.metrics.type.supporting
        color: Theme.palette.text.secondaryLabel
        wrapMode: Text.Wrap
    }

    Repeater {
        model: ScriptModel { values: page.networks }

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
                : connected ? (page.confirmNetwork === modelData ? I18n.strings.disconnectConfirm : I18n.strings.connected)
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
            font.pixelSize: Theme.metrics.type.supporting
            color: Theme.palette.text.label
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
            font.pixelSize: Theme.metrics.type.body
            color: Theme.palette.text.label
            placeholderTextColor: Theme.palette.text.placeholder
            background: Rectangle {
                radius: 6
                color: Theme.palette.surface.content
                border.color: password.activeFocus ? Theme.palette.control.accent : Theme.palette.state.border
            }
            onAccepted: page.submitPassword()
            // Escape cancels the password entry; the popover closes only from the next one.
            Keys.onEscapePressed: page.reset()
        }

        RowLayout {
            Layout.fillWidth: true

            Controls.Button {
                text: I18n.strings.cancel
                onClicked: page.reset()
            }

            Controls.Button {
                text: I18n.strings.connectAction
                enabled: !!page.passwordNetwork && !page.passwordNetwork.stateChanging && password.text.length > 0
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
        font.pixelSize: Theme.metrics.type.supporting
        color: Theme.palette.text.label
    }

    ConnectivityRow {
        visible: page.radioOn && !page.passwordNetwork
        enabled: !NetworkStatus.wifiScanning && !page.pendingNetwork
        text: NetworkStatus.wifiScanning ? I18n.strings.wifiScanning : I18n.strings.wifiScan
        onClicked: NetworkStatus.scanWifi()
    }

    ConnectivityRow {
        text: I18n.strings.networkSettings
        onClicked: page.openSettings()
    }
}
