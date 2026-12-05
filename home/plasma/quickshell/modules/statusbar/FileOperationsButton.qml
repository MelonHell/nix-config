import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import qs.design
import qs.i18n
import qs.services

StatusButton {
    id: button

    required property Item popupAnchor

    text: I18n.strings.fileOperations
    symbol: "fileOperations"
    visible: FileOperations.jobs.activeJobsCount > 0 || selected
    selected: operations.visible
    onClicked: selected ? operations.close() : operations.open()

    StatusPopover {
        id: operations
        parent: button.popupAnchor
        closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutsideParent
        width: 320
        height: Math.min(contents.implicitHeight, 350) + topPadding + bottomPadding

        contentItem: Controls.ScrollView {
            id: scroll
            clip: true
            contentWidth: availableWidth
            Controls.ScrollBar.horizontal.policy: Controls.ScrollBar.AlwaysOff

            ColumnLayout {
                id: contents
                width: scroll.availableWidth
                spacing: 10

                Controls.Label {
                    Layout.fillWidth: true
                    text: I18n.strings.fileOperations
                    font.weight: Font.DemiBold
                }
                Controls.Label {
                    Layout.fillWidth: true
                    visible: FileOperations.jobs.activeJobsCount === 0
                    text: I18n.strings.noFileOperations
                    color: Theme.colors.notificationSecondaryText
                    wrapMode: Text.Wrap
                }

                Repeater {
                    model: FileOperations.jobs

                    FileOperationRow {
                        Layout.fillWidth: true
                    }
                }
            }
        }
    }
}
