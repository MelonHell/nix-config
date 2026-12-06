pragma Singleton
import QtQuick
import Quickshell

// One popup open at a time takes keyboard focus from the active window. The first opening
// remembers that window and the last closing gives it back, whichever panel the popups belong to.
// The dock restores its own focus (DockWindow) and does not take part.
Singleton {
    id: focus

    property TaskService taskService
    property string previousWindowId: ""
    property bool focusChanged: false
    readonly property var owners: new Set()

    function open(owner: QtObject): void {
        if (owners.has(owner)) return
        // A restore still pending from a popup that has just closed keeps its window.
        if (owners.size === 0 && !previousWindowId) {
            previousWindowId = taskService.windowId(taskService.tasks.activeTask)
            focusChanged = false
        }
        owners.add(owner)
    }

    // The application menu knows the window it belongs to better than the active task at the moment of opening.
    function adopt(windowId: string): void {
        previousWindowId = windowId
    }

    function forget(): void {
        previousWindowId = ""
    }

    function close(owner: QtObject): void {
        if (owners.delete(owner) && owners.size === 0) Qt.callLater(restore)
    }

    function restore(): void {
        if (owners.size > 0) return
        const id = previousWindowId
        previousWindowId = ""
        const active = taskService.windowId(taskService.tasks.activeTask)
        if (!id || focusChanged || (active && active !== id)) return
        const index = taskService.windowIndex(id)
        if (index.valid) taskService.tasks.requestActivate(index)
    }

    Connections {
        target: focus.taskService?.tasks ?? null
        function onActiveTaskChanged() {
            const active = focus.taskService.windowId(focus.taskService.tasks.activeTask)
            if (active && active !== focus.previousWindowId) focus.focusChanged = true
        }
    }
}
