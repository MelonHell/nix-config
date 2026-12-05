import QtQuick
import qs.design

Item {
    id: anchor
    required property Item button

    // Qt Wayland places a plain Popup.Window at its parent item's top edge.
    y: Theme.metrics.menuBarHeight
    width: button.width
    height: 1
    containmentMask: QtObject {
        function contains(point: point): bool {
            return anchor.button.contains(anchor.mapToItem(anchor.button, point))
        }
    }
}
