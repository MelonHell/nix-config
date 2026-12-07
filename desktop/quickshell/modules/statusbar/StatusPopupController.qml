import QtQuick
import Quickshell

QtObject {
    id: controller
    required property Item panelContent
    required property ShellScreen screen
    property var owners: []
    readonly property bool held: owners.length > 0
    readonly property int edge: 4
    readonly property int availableWidth: Math.max(1, Math.min(screen?.width ?? 1, panelContent?.width ?? 1) - 2 * edge)

    // Tracks which popups are open on this panel; the window focus bookkeeping is shared in PopupFocus.
    function show(owner): void {
        if (!owners.includes(owner)) owners = [...owners, owner]
    }

    function hide(owner): void {
        owners = owners.filter(entry => entry !== owner)
    }
}
