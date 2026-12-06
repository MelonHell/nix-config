import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts

// A popover whose column of children scrolls once it outgrows maximumBodyHeight.
StatusPopover {
    id: popover

    property real maximumBodyHeight: 350
    property real bodySpacing: 7
    readonly property alias scrollView: scroll
    default property alias body: column.data

    height: Math.min(column.implicitHeight, maximumBodyHeight) + topPadding + bottomPadding

    contentItem: Controls.ScrollView {
        id: scroll
        clip: true
        contentWidth: availableWidth
        Controls.ScrollBar.horizontal.policy: Controls.ScrollBar.AlwaysOff

        ColumnLayout {
            id: column
            width: scroll.availableWidth
            spacing: popover.bodySpacing
        }
    }
}
