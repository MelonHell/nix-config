pragma Singleton
import QtQuick
import Quickshell
import Sequoia.Launcher
import org.kde.taskmanager as TaskManager

Singleton {
    id: service

    readonly property TaskManager.TasksModel tasks: TaskService.tasks

    TaskManager.VirtualDesktopInfo { id: desktops }
    TaskManager.ActivityInfo { id: activities }

    function canHideWindow(index): bool {
        const roles = TaskManager.AbstractTasksModel
        return tasks.data(index, roles.IsMinimizable) && !tasks.data(index, roles.IsMinimized)
    }

    // Whether the window is on the current virtual desktop and activity.
    function isCurrent(index): bool {
        const roles = TaskManager.AbstractTasksModel
        const screen = tasks.data(index, roles.ScreenGeometry)
        const desktop = (screen ? desktops.currentDesktopByScreenGeometry(screen) : null) ?? desktops.currentDesktop
        const windowDesktops = tasks.data(index, roles.VirtualDesktops) ?? []
        if (desktop && windowDesktops.length && !windowDesktops.includes(desktop)) return false

        const windowActivities = tasks.data(index, roles.Activities) ?? []
        return !(activities.currentActivity && windowActivities.length && !windowActivities.includes(activities.currentActivity))
    }

    function otherVisibleWindows(row: int): var {
        const roles = TaskManager.AbstractTasksModel
        const selected = tasks.makeModelIndex(row)
        if (!selected.valid) return []
        const appId = tasks.data(selected, roles.AppId)
        const launcher = String(tasks.data(selected, roles.LauncherUrlWithoutIcon) || "")
        const result = []
        for (let other = 0; other < tasks.count; ++other) {
            if (other === row) continue
            const task = tasks.makeModelIndex(other)
            if ((appId && tasks.data(task, roles.AppId) === appId)
                || (launcher && String(tasks.data(task, roles.LauncherUrlWithoutIcon)) === launcher)) continue

            for (const window of TaskService.windowsAt(other)) {
                const index = window.index
                const pid = Number(tasks.data(index, roles.AppPid))
                if (pid === Quickshell.processId || !canHideWindow(index)) continue

                if (!isCurrent(index)) continue
                result.push(window)
            }
        }
        return result
    }

    function windowCommands(row: int): var {
        const roles = TaskManager.AbstractTasksModel
        const windows = TaskService.windowsAt(row)
        return {
            hide: windows.some(window => canHideWindow(window.index)),
            hideOthers: otherVisibleWindows(row).length > 0,
            quit: windows.some(window => tasks.data(window.index, roles.IsClosable)),
            forceQuit: windows.some(window => windowProcessId(window.index) > 0)
        }
    }

    function windowProcessId(index): int {
        const pid = Number(tasks.data(index, TaskManager.AbstractTasksModel.AppPid))
        return Number.isInteger(pid) && pid > 1 && pid <= 2147483647 && pid !== Quickshell.processId ? pid : 0
    }

    function hideWindows(row: int, others: bool) {
        for (const window of others ? otherVisibleWindows(row) : TaskService.windowsAt(row)) {
            if (canHideWindow(window.index)) tasks.requestToggleMinimized(window.index)
        }
    }

    function quitWindows(row: int, force: bool) {
        const windows = TaskService.windowsAt(row)
        if (force) {
            ApplicationLauncher.forceQuitWindows(windows.map(window => ({uuid: window.uuid, pid: windowProcessId(window.index)})))
        } else {
            for (const window of windows) {
                if (tasks.data(window.index, TaskManager.AbstractTasksModel.IsClosable)) tasks.requestClose(window.index)
            }
        }
    }

    // Rows of the dock model also include launchers of pinned applications; only windows count.
    function applicationRow(desktopEntry: string): int {
        const roles = TaskManager.AbstractTasksModel
        if (!desktopEntry) return -1
        for (let row = 0; row < tasks.count; row++) {
            const index = tasks.makeModelIndex(row)
            if (tasks.data(index, roles.AppId) === desktopEntry + ".desktop"
                    && (tasks.data(index, roles.IsWindow) || tasks.data(index, roles.IsGroupParent)))
                return row
        }
        return -1
    }

    // Plasma's fallback for a notification without a default action: raise the application's window.
    function activateApplication(desktopEntry: string): bool {
        const row = applicationRow(desktopEntry)
        if (row < 0) return false
        const roles = TaskManager.AbstractTasksModel
        const parent = tasks.makeModelIndex(row)
        let target = parent
        if (tasks.data(parent, roles.IsGroupParent)) {
            // The window highest in the stacking order is the one used last.
            let topStacking = -1
            target = null
            for (let child = 0; child < tasks.rowCount(parent); child++) {
                const index = tasks.makeModelIndex(row, child)
                const stacking = tasks.data(index, roles.StackingOrder)
                if (stacking > topStacking) {
                    target = index
                    topStacking = stacking
                }
            }
        }
        if (!target) return false
        tasks.requestActivate(target)
        return true
    }
}
