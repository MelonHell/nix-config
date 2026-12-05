import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import Quickshell
import qs.design
import qs.i18n
import qs.services

StatusButton {
    id: button

    required property Item popupAnchor

    readonly property var disconnectedOperations: Object.entries(RemovableDevices.operations)
        .filter(([id]) => !RemovableDevices.drives.some(drive => drive.id === Number(id)))
        .map(([, operation]) => operation)

    text: I18n.strings.removableDevices
    imageSource: Quickshell.iconPath("media-eject")
    visible: RemovableDevices.drives.length > 0 || devices.visible
        || disconnectedOperations.length > 0 || RemovableDevices.feedback !== null
    selected: devices.visible
    onClicked: selected ? devices.close() : devices.open()

    function resultText(feedback) {
        switch (feedback.status) {
        case "removed": return I18n.strings.deviceRemoved
        case "unmounted": return I18n.strings.deviceUnmounted
        case "opened": return I18n.strings.deviceOpened
        case "busy": return I18n.strings.deviceBusy
        case "changed": return I18n.strings.deviceChanged
        default: return feedback.operation === "open" ? I18n.strings.deviceOpenFailed : I18n.strings.deviceRemoveFailed
        }
    }

    StatusPopover {
        id: devices
        parent: button.popupAnchor
        closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutsideParent
        width: 310
        height: Math.min(contents.implicitHeight, 350) + topPadding + bottomPadding

        contentItem: Controls.ScrollView {
            id: scroll
            clip: true
            contentWidth: availableWidth
            Controls.ScrollBar.horizontal.policy: Controls.ScrollBar.AlwaysOff

            ColumnLayout {
                id: contents
                width: scroll.availableWidth
                spacing: 6

                Controls.Label {
                    Layout.fillWidth: true
                    visible: RemovableDevices.drives.length === 0 && !RemovableDevices.feedback
                        && button.disconnectedOperations.length === 0
                    text: I18n.strings.noRemovableDevices
                    wrapMode: Text.Wrap
                }

                Repeater {
                    model: RemovableDevices.drives

                    ColumnLayout {
                        id: drive
                        required property var modelData
                        readonly property var operation: RemovableDevices.operations[modelData.id]
                        Layout.fillWidth: true
                        spacing: 3

                        Controls.Label {
                            Layout.fillWidth: true
                            text: drive.modelData.label
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            font.weight: Font.DemiBold
                        }

                        Repeater {
                            model: drive.modelData.volumes
                            ShellMenuItem {
                                id: openVolume
                                required property var modelData
                                Layout.fillWidth: true
                                implicitWidth: 120
                                enabled: !drive.operation
                                text: I18n.strings.openDeviceInDolphin.arg(modelData.label)
                                highlighted: hovered || visualFocus
                                onTriggered: RemovableDevices.request("open", drive.modelData, modelData)
                                contentItem: Text {
                                    text: openVolume.text
                                    textFormat: Text.PlainText
                                    color: openVolume.ink
                                    font: openVolume.font
                                    verticalAlignment: Text.AlignVCenter
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        ShellMenuItem {
                            Layout.fillWidth: true
                            enabled: !drive.operation
                            text: I18n.strings.removeDevice
                            highlighted: hovered || visualFocus
                            onTriggered: RemovableDevices.request("remove", drive.modelData)
                        }

                        Controls.Label {
                            Layout.fillWidth: true
                            visible: !!drive.operation
                            text: drive.operation?.operation === "open"
                                ? I18n.strings.deviceOpening : I18n.strings.deviceRemoving
                            wrapMode: Text.Wrap
                        }
                    }
                }

                Repeater {
                    model: button.disconnectedOperations
                    Controls.Label {
                        required property var modelData
                        Layout.fillWidth: true
                        text: modelData.label + "\n" + (modelData.operation === "open"
                            ? I18n.strings.deviceOpening : I18n.strings.deviceRemoving)
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                    }
                }

                Controls.Label {
                    readonly property var feedback: RemovableDevices.feedback
                    Layout.fillWidth: true
                    visible: feedback !== null
                    text: feedback ? feedback.label + "\n" + button.resultText(feedback)
                        + (feedback.detail ? "\n" + feedback.detail : "") : ""
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                }
            }
        }
    }
}
