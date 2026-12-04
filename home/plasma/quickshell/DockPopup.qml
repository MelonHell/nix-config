import QtQuick
import Quickshell

PopupWindow {
    id: popup
    required property Item tile
    anchor.item: tile
    anchor.edges: Edges.Top
    anchor.gravity: Edges.Top
    anchor.adjustment: PopupAdjustment.SlideX | PopupAdjustment.SlideY
    visible: false
    color: "transparent"

    function open() { visible = true }
    function close() { visible = false }

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: "#f22b2b30"
        border.color: "#646467"
    }
    Shortcut { sequence: "Escape"; enabled: popup.visible && popup.grabFocus; onActivated: popup.close() }
}
