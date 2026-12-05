import QtQuick
import Quickshell.Wayland
import qs.services

QtObject {
    id: focus

    required property TaskService taskService
    required property bool blocked

    property string previousWindowId: ""
    property var previousToplevel: null
    property bool focusChanged: false
    property int generation: 0

    function remember(): void {
        previousWindowId = taskService.windowId(taskService.tasks.activeTask)
        previousToplevel = ToplevelManager.activeToplevel
        focusChanged = false
        generation++
    }

    function restore(): void {
        const id = previousWindowId
        const opening = generation
        Qt.callLater(() => {
            const active = taskService.windowId(taskService.tasks.activeTask)
            const toplevel = ToplevelManager.activeToplevel
            if (!id || opening !== generation || focusChanged || (active && active !== id)
                    || blocked || NotificationService.centerScreen || (toplevel && toplevel !== previousToplevel)) return
            const index = taskService.windowIndex(id)
            if (index.valid) taskService.tasks.requestActivate(index)
        })
    }

    property Connections taskChanges: Connections {
        target: focus.taskService.tasks
        function onActiveTaskChanged() {
            const active = focus.taskService.windowId(focus.taskService.tasks.activeTask)
            if (active && active !== focus.previousWindowId) focus.focusChanged = true
        }
    }
}
