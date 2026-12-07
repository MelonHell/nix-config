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
    readonly property bool panelActive: panelContent.Window.window?.active ?? false

    onPanelActiveChanged: {
        if (panelActive)
            for (const owner of owners) PopupFocus.capture(owner)
    }

    function show(owner): void {
        if (owners.includes(owner)) return
        PopupFocus.open(owner, screen, false)
        owners = [...owners, owner]
        capture(owner)
    }

    function capture(owner): void {
        if (panelActive || owner.contentItem?.Window.window?.active)
            PopupFocus.capture(owner)
    }

    function hide(owner): void {
        owners = owners.filter(entry => entry !== owner)
        PopupFocus.close(owner)
    }
}
