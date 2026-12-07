import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import NewUi.Launcher
import org.kde.taskmanager as TaskManager

Scope {
    id: service
    required property DockPreferences preferences
    readonly property alias tasks: applications
    readonly property alias minimizedTasks: minimized
    readonly property alias currentDesktop: desktops.currentDesktop
    readonly property alias currentActivity: activities.currentActivity
    readonly property var connectedScreens: Quickshell.screens.filter(screen => screen.name && screen.width > 0 && screen.height > 0)
    property rect activeTaskScreenGeometry
    readonly property var thumbnailRequests: new Map()
    readonly property ShellScreen activeScreen: {
        return screenForGeometry(activeTaskScreenGeometry)
            ?? ToplevelManager.activeToplevel?.screens.find(screen => connectedScreens.includes(screen)) ?? null
    }

    function screenForGeometry(geometry): ShellScreen {
        return geometry ? connectedScreens.find(screen => screen.x === geometry.x && screen.y === geometry.y
            && screen.width === geometry.width && screen.height === geometry.height) ?? null : null
    }

    function screenForWindow(index): ShellScreen {
        return index?.valid ? screenForGeometry(applications.data(index, TaskManager.AbstractTasksModel.ScreenGeometry)) : null
    }

    Component { id: thumbnailRequest; TaskManager.ScreencastingRequest {} }

    function acquireThumbnail(uuid: string): var {
        let entry = thumbnailRequests.get(uuid)
        if (!entry) {
            entry = { request: thumbnailRequest.createObject(service, {uuid}), count: 0 }
            thumbnailRequests.set(uuid, entry)
        }
        entry.count++
        return entry.request
    }

    function releaseThumbnail(uuid: string): void {
        const entry = thumbnailRequests.get(uuid)
        if (entry && --entry.count === 0) {
            thumbnailRequests.delete(uuid)
            entry.request?.destroy()
        }
    }

    function desktopId(launcher): string {
        return String(launcher || "").split("/").pop().replace(/^applications:/, "").replace(/\.desktop$/, "")
    }

    function launcherFor(id: string): string {
        return applications.launcherList.find(url => desktopId(url) === id) || ""
    }

    function pin(id: string) {
        applications.requestAddLauncher("applications:" + id + ".desktop")
    }

    function windowId(index): string {
        const roles = TaskManager.AbstractTasksModel
        if (!index?.valid || !applications.data(index, roles.IsWindow)) return ""
        return String(applications.data(index, roles.WinIdList)?.[0] || "")
    }

    function windowIndex(id: string): var {
        for (let row = 0; row < applications.count; ++row) {
            const match = windowsAt(row).find(window => window.uuid === id)
            if (match) return match.index
        }
        return applications.makeModelIndex(-1)
    }

    function windowsAt(row: int): var {
        const parent = applications.makeModelIndex(row)
        if (!parent.valid) return []

        const roles = TaskManager.AbstractTasksModel
        const group = applications.data(parent, roles.IsGroupParent)
        const count = group ? applications.rowCount(parent) : 1
        const windows = []
        for (let child = 0; child < count; child++) {
            const index = group ? applications.makeModelIndex(row, child) : parent
            const uuid = windowId(index)
            if (!uuid) continue

            const app = applications.data(index, roles.AppName) || applications.data(parent, roles.AppName) || ""
            const title = applications.data(index, Qt.DisplayRole) || app
            windows.push({ index, uuid, title, app })
        }
        return windows
    }

    function canHideWindow(index): bool {
        const roles = TaskManager.AbstractTasksModel
        return applications.data(index, roles.IsMinimizable) && !applications.data(index, roles.IsMinimized)
    }

    function isCurrent(index): bool {
        if (!index?.valid) return false
        const roles = TaskManager.AbstractTasksModel
        const screen = applications.data(index, roles.ScreenGeometry)
        const desktop = (screen ? desktops.currentDesktopByScreenGeometry(screen) : null) ?? desktops.currentDesktop
        const windowDesktops = applications.data(index, roles.VirtualDesktops) ?? []
        if (desktop && windowDesktops.length && !windowDesktops.includes(desktop)) return false

        const windowActivities = applications.data(index, roles.Activities) ?? []
        return !(activities.currentActivity && windowActivities.length && !windowActivities.includes(activities.currentActivity))
    }

    function canRestoreFocus(index): bool {
        return isCurrent(index) && !applications.data(index, TaskManager.AbstractTasksModel.IsMinimized)
    }

    function otherVisibleWindows(row: int): var {
        const roles = TaskManager.AbstractTasksModel
        const selected = applications.makeModelIndex(row)
        if (!selected.valid) return []
        const appId = applications.data(selected, roles.AppId)
        const launcher = String(applications.data(selected, roles.LauncherUrlWithoutIcon) || "")
        const result = []
        for (let other = 0; other < applications.count; ++other) {
            if (other === row) continue
            const task = applications.makeModelIndex(other)
            if ((appId && applications.data(task, roles.AppId) === appId)
                || (launcher && String(applications.data(task, roles.LauncherUrlWithoutIcon)) === launcher)) continue

            for (const window of windowsAt(other)) {
                const index = window.index
                const pid = Number(applications.data(index, roles.AppPid))
                if (pid === Quickshell.processId || !canHideWindow(index) || !isCurrent(index)) continue
                result.push(window)
            }
        }
        return result
    }

    function windowCommands(row: int): var {
        const roles = TaskManager.AbstractTasksModel
        const windows = windowsAt(row)
        return {
            hide: windows.some(window => canHideWindow(window.index)),
            hideOthers: otherVisibleWindows(row).length > 0,
            quit: windows.some(window => applications.data(window.index, roles.IsClosable)),
            forceQuit: windows.some(window => windowProcessId(window.index) > 0)
        }
    }

    function windowProcessId(index): int {
        const pid = Number(applications.data(index, TaskManager.AbstractTasksModel.AppPid))
        return Number.isInteger(pid) && pid > 1 && pid <= 2147483647 && pid !== Quickshell.processId ? pid : 0
    }

    function hideWindows(row: int, others: bool) {
        for (const window of others ? otherVisibleWindows(row) : windowsAt(row)) {
            if (canHideWindow(window.index)) applications.requestToggleMinimized(window.index)
        }
    }

    function quitWindows(row: int, force: bool) {
        const windows = windowsAt(row)
        if (force) {
            ApplicationLauncher.forceQuitWindows(windows.map(window => ({uuid: window.uuid, pid: windowProcessId(window.index)})))
        } else {
            for (const window of windows) {
                if (applications.data(window.index, TaskManager.AbstractTasksModel.IsClosable)) applications.requestClose(window.index)
            }
        }
    }

    TaskManager.VirtualDesktopInfo { id: desktops }
    TaskManager.ActivityInfo { id: activities }

    function updateActiveTaskScreenGeometry() {
        const active = applications.activeTask
        const geometry = active.valid ? applications.data(active, TaskManager.AbstractTasksModel.ScreenGeometry) : null
        activeTaskScreenGeometry = geometry ?? Qt.rect(0, 0, 0, 0)
    }

    TaskManager.TasksModel {
        id: applications
        property bool initialized: false
        filterByScreen: false
        groupMode: TaskManager.TasksModel.GroupApplications
        groupingWindowTasksThreshold: -1
        sortMode: TaskManager.TasksModel.SortManual
        separateLaunchers: true
        launchInPlace: true
        hideActivatedLaunchers: true

        Component.onCompleted: {
            launcherList = preferences.restoreLaunchers()
            initialized = true
            Qt.callLater(service.refreshRecent)
            Qt.callLater(service.updateActiveTaskScreenGeometry)
        }
        onLauncherListChanged: {
            if (initialized) preferences.saveLaunchers(launcherList)
            Qt.callLater(service.refreshRecent)
        }
        onActiveTaskChanged: {
            Qt.callLater(service.refreshRecent)
            Qt.callLater(service.updateActiveTaskScreenGeometry)
        }
        onDataChanged: (topLeft, bottomRight, roles) => {
            if (!roles.length || roles.includes(TaskManager.AbstractTasksModel.LauncherUrlWithoutIcon))
                Qt.callLater(service.refreshRecent)
            if (!roles.length || roles.includes(TaskManager.AbstractTasksModel.ScreenGeometry))
                Qt.callLater(service.updateActiveTaskScreenGeometry)
        }
        onCountChanged: Qt.callLater(service.refreshRecent)
        onModelReset: {
            Qt.callLater(service.refreshRecent)
            Qt.callLater(service.updateActiveTaskScreenGeometry)
        }
    }

    // Keep the last focused applications, including windows opened outside the dock.
    // The desktop ID survives window destruction, logout and launcher reordering.
    readonly property ScriptModel recentEntries: ScriptModel {}
    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { Qt.callLater(service.refreshRecent) }
    }
    function refreshRecent() {
        if (!applications.initialized) return
        const roles = TaskManager.AbstractTasksModel
        const desktopId = idx => service.desktopId(applications.data(idx, roles.LauncherUrlWithoutIcon))
        const active = applications.activeTask
        if (active.valid) {
            const id = desktopId(active)
            if (id && DesktopEntries.byId(id)) preferences.remember(id)
        }
        const present = new Set()
        for (let i = 0; i < applications.count; i++)
            present.add(desktopId(applications.makeModelIndex(i)))
        service.recentEntries.values = preferences.history.filter(id => !present.has(id))
            .map(id => DesktopEntries.byId(id)).filter(Boolean).slice(0, 3)
    }

    TaskManager.TasksModel {
        id: minimized
        groupMode: TaskManager.TasksModel.GroupDisabled
        filterNotMinimized: true
    }
    Connections {
        target: service.preferences
        function onHistoryChanged() { Qt.callLater(service.refreshRecent) }
    }
    property var indicators: ({})
    ServiceProcess {
        command: ["dock-indicators"]
        onExited: service.indicators = ({})
        stdout: SplitParser {
            onRead: line => {
                try {
                    const snapshot = JSON.parse(line)
                    if (!snapshot || typeof snapshot !== "object" || Array.isArray(snapshot))
                        throw new Error("expected an object")
                    service.indicators = snapshot
                } catch (error) {
                    console.warn("Dock indicators: invalid helper output", error)
                }
            }
        }
    }
}
