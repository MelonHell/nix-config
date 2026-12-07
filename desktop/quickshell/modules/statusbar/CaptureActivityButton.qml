import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import qs.design
import qs.i18n
import qs.services

PopoverButton {
    id: button

    readonly property var captures: [
        { symbol: "microphone", text: I18n.strings.captureMicrophone, names: CaptureActivity.details.microphone },
        { symbol: "camera", text: I18n.strings.captureCamera, names: CaptureActivity.details.camera },
        { symbol: "screenCapture", text: I18n.strings.captureScreen, names: CaptureActivity.details.screen }
    ].filter(capture => capture.names.length > 0)

    text: captures.map(capture => capture.text).join(", ")
    visible: CaptureActivity.active || selected

    // The button keeps its widest width while the popover is open, so the popover does not slide as captures end.
    property real heldWidth: 0

    contentItem: Item {
        implicitWidth: button.selected ? Math.max(icons.implicitWidth, button.heldWidth) : icons.implicitWidth
        Row {
            id: icons
            anchors.centerIn: parent
            spacing: 4
            onImplicitWidthChanged: if (button.selected) button.heldWidth = Math.max(button.heldWidth, implicitWidth)

            Repeater {
                model: button.captures
                StatusSymbol {
                    required property var modelData
                    symbol: modelData.symbol
                }
            }
        }
    }

    popover: StatusPopover {
        id: popup
        preferredWidth: 264
        onAboutToShow: button.heldWidth = icons.implicitWidth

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

                        ShellText {
                            Layout.fillWidth: true
                            text: modelData.text
                            role: ShellText.Section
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
