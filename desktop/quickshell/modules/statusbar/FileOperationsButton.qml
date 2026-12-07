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

    ScrollingPopover {
        id: operations
        anchorItem: button.popupAnchor
        preferredWidth: 320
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
