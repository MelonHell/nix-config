import QtQuick
import qs.design
import Quickshell

PopupWindow {
    id: popup
    required property DockTile owner
    readonly property ShellScreen ownerScreen: owner?.dock?.screen ?? null
    anchor.item: owner
    DockHold { dock: popup.owner.dock; active: popup.visible }
    anchor.edges: Edges.Top
    anchor.gravity: Edges.Top
    anchor.adjustment: PopupAdjustment.SlideX | PopupAdjustment.SlideY
    visible: false
    contentItem.palette: Theme.controls
    color: "transparent"

    function open() { if (ownerScreen) visible = true }
    function close() { visible = false }
    onOwnerScreenChanged: if (visible) close()

    Rectangle {
        anchors.fill: parent
        radius: Theme.metrics.popupRadius
        color: Theme.colors.popupBackground
        border.color: Theme.colors.popupBorder
    }
    Shortcut { sequence: "Escape"; enabled: popup.visible && popup.grabFocus; onActivated: popup.close() }
}
