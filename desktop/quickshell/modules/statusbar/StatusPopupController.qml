import QtQuick
import Quickshell
import qs.services

QtObject {
    id: controller
    required property Item panelContent
    required property ShellScreen screen
    property var owners: []
    readonly property bool held: owners.length > 0
    readonly property int edge: 4
    readonly property int availableWidth: Math.max(1, Math.min(screen?.width ?? 1, panelContent?.width ?? 1) - 2 * edge)

    function show(owner): void {
        if (owners.includes(owner)) return
        PopupFocus.open(owner, screen, false)
        owners = [...owners, owner]
    }

    function capture(owner): void {
        if (owner.contentItem?.Window.window?.active)
            PopupFocus.capture(owner)
    }

    function hide(owner): void {
        owners = owners.filter(entry => entry !== owner)
        PopupFocus.close(owner)
    }
}
