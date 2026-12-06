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
        anchorItem: button.popupAnchor
        closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutsideParent
        preferredWidth: 320
        height: Math.min(scroll.bodyImplicitHeight, 350) + topPadding + bottomPadding

        contentItem: ShellScrollView {
            id: scroll
            bodySpacing: 10

            Controls.Label {
                Layout.fillWidth: true
                text: I18n.strings.fileOperations
                font.weight: Font.DemiBold
            }
            Controls.Label {
                Layout.fillWidth: true
                visible: FileOperations.jobs.activeJobsCount === 0
                text: I18n.strings.noFileOperations
                color: Theme.palette.text.secondaryLabel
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
