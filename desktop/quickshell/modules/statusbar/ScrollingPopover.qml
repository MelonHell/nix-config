import QtQuick
import qs.design

// A popover whose column of children scrolls once it outgrows maximumBodyHeight.
StatusPopover {
    id: popover

    property real maximumBodyHeight: 350
    property real bodySpacing: 7
    readonly property alias scrollView: scroll
    default property alias body: scroll.body

    height: Math.min(scroll.bodyImplicitHeight, maximumBodyHeight) + topPadding + bottomPadding

    contentItem: ShellScrollView {
        id: scroll
        bodySpacing: popover.bodySpacing
    }
}
