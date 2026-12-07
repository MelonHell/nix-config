import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.design

ShellWindow {
    id: tooltip
    required property ShellScreen targetScreen
    required property Item panelContent
    property TrayItemButton owner
    readonly property int gap: 4
    readonly property point ownerBottom: owner?.mapToItem(panelContent, owner.width / 2, owner.height) ?? Qt.point(0, 0)

    // A separate input-transparent surface can extend past the bar without
    // joining Qt's popup stack or changing the overflow grid's grab.
    anchors { top: true; left: true; right: true }
    screen: targetScreen
    margins.top: Math.max(0, Math.min((targetScreen?.height ?? 0) - bubble.height, Math.round(ownerBottom.y + gap)))
    implicitHeight: bubble.height
    exclusionMode: ExclusionMode.Ignore
    // KWin uses the namespace to exclude tooltips from window-scale animations.
    namespace: "tooltip"
    layer: WlrLayer.Overlay
    mask: Region {}
    visible: !!targetScreen && (owner?.tooltipEligible ?? false)

    Tooltip {
        id: bubble
        subject: tooltip.visible ? tooltip.owner : null
        title: tooltip.owner?.text ?? ""
        description: tooltip.owner?.tooltipDescription ?? ""
        anchorX: tooltip.ownerBottom.x
        arrowUp: true
    }
}
