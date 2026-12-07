import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import qs.design
import qs.i18n
import qs.services

StatusButton {
    id: button

    required property Item popupAnchor

    readonly property var captures: [
        { symbol: "microphone", text: I18n.strings.captureMicrophone, names: CaptureActivity.details.microphone },
        { symbol: "camera", text: I18n.strings.captureCamera, names: CaptureActivity.details.camera },
        { symbol: "screenCapture", text: I18n.strings.captureScreen, names: CaptureActivity.details.screen }
    ].filter(capture => capture.names.length > 0)

    property real heldIconWidth: 0

    text: captures.length ? captures.map(capture => capture.text).join(", ") : I18n.strings.captureEnded
    visible: CaptureActivity.active || popup.visible
    selected: popup.visible
    onClicked: selected ? popup.close() : popup.open()

    contentItem: Item {
        implicitWidth: Math.max(button.heldIconWidth, icons.implicitWidth)
        Row {
            id: icons
            anchors.centerIn: parent
            spacing: 4
            onImplicitWidthChanged: if (popup.visible) button.heldIconWidth = Math.max(button.heldIconWidth, implicitWidth)

            Repeater {
                model: button.captures
                StatusSymbol {
                    required property var modelData
                    symbol: modelData.symbol
                }
            }
        }
    }

    StatusPopover {
        id: popup
        anchorItem: button.popupAnchor
        preferredWidth: 264
        onAboutToShow: button.heldIconWidth = icons.implicitWidth
        onClosed: button.heldIconWidth = 0

        contentItem: ColumnLayout {
            spacing: 8

            Repeater {
                model: button.captures
                RowLayout {
                    required property var modelData
                    readonly property string apps: modelData.names.filter(Boolean).join(", ")
                    Layout.fillWidth: true
                    spacing: 8

                    StatusSymbol {
                        symbol: modelData.symbol
                        Layout.alignment: Qt.AlignTop
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3

                        Controls.Label {
                            Layout.fillWidth: true
                            text: modelData.text
                            textFormat: Text.PlainText
                            font.weight: Font.DemiBold
                            wrapMode: Text.Wrap
                        }

                        Controls.Label {
                            Layout.fillWidth: true
                            visible: !!apps
                            text: apps
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            Controls.Label {
                Layout.fillWidth: true
                visible: !CaptureActivity.active
                text: I18n.strings.captureEnded
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
            }
        }
    }
}
