import QtQuick
import Quickshell.Wayland
import org.kde.taskmanager as Tasks
import qs.services

QtObject {
    id: focus

    required property Tasks.TasksModel tasks
    required property bool blocked

    property string previousWindowId: ""
    property var previousToplevel: null
    property bool focusChanged: false
    property int generation: 0

    function windowId(index): string {
        if (!index?.valid || !tasks.data(index, Tasks.AbstractTasksModel.IsWindow)) return ""
        return String(tasks.data(index, Tasks.AbstractTasksModel.WinIdList)?.[0] || "")
    }

    function remember(): void {
        previousWindowId = windowId(tasks.activeTask)
        previousToplevel = ToplevelManager.activeToplevel
        focusChanged = false
        generation++
    }

    function activateWindow(id: string): void {
        for (let row = 0; row < tasks.count; ++row) {
            const index = tasks.makeModelIndex(row)
            if (windowId(index) === id) {
                tasks.requestActivate(index)
                return
            }
            const children = tasks.data(index, Tasks.AbstractTasksModel.ChildCount) || 0
            for (let child = 0; child < children; ++child) {
                const childIndex = tasks.makeModelIndex(row, child)
                if (windowId(childIndex) === id) {
                    tasks.requestActivate(childIndex)
                    return
                }
            }
        }
    }

    function restore(): void {
        const id = previousWindowId
        const opening = generation
        Qt.callLater(() => {
            const active = windowId(tasks.activeTask)
            const toplevel = ToplevelManager.activeToplevel
            if (!id || opening !== generation || focusChanged || (active && active !== id)
                    || blocked || NotificationService.centerScreen || (toplevel && toplevel !== previousToplevel)) return
            activateWindow(id)
        })
    }

    property Connections taskChanges: Connections {
        target: focus.tasks
        function onActiveTaskChanged() {
            const active = focus.windowId(focus.tasks.activeTask)
            if (active && active !== focus.previousWindowId) focus.focusChanged = true
        }
    }
}
