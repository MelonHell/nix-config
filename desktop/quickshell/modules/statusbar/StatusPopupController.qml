import QtQuick
import Quickshell
import qs.services

QtObject {
    id: controller
    required property Item panelContent
    required property ShellScreen screen
    required property TaskService taskService
    property var owners: []
    readonly property bool held: owners.length > 0
    readonly property int edge: 4
    readonly property int availableWidth: Math.max(1, Math.min(screen?.width ?? 1, panelContent?.width ?? 1) - 2 * edge)
    readonly property PopupFocus windowFocus: PopupFocus {
        taskService: controller.taskService
        blocked: controller.held || !controller.screen
    }

    function show(owner, remember = true): void {
        if (owners.includes(owner)) return
        if (!held && remember) windowFocus.remember()
        owners = [...owners, owner]
    }

    function hide(owner, restore = true): void {
        const next = owners.filter(entry => entry !== owner)
        if (next.length === owners.length) return
        owners = next
        if (!held && restore) windowFocus.restore()
    }
}
