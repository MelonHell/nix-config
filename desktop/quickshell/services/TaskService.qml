import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import org.kde.taskmanager as TaskManager

Scope {
    id: service
    required property DockPreferences preferences
    readonly property alias tasks: applications
    readonly property alias minimizedTasks: minimized
    readonly property var connectedScreens: Quickshell.screens.filter(screen => screen.name && screen.width > 0 && screen.height > 0)
    property rect activeTaskScreenGeometry
    readonly property ShellScreen activeScreen: {
        const geometry = activeTaskScreenGeometry
        const matchingScreen = connectedScreens.find(screen => screen.x === geometry.x && screen.y === geometry.y
            && screen.width === geometry.width && screen.height === geometry.height)
        return matchingScreen ?? ToplevelManager.activeToplevel?.screens.find(screen => connectedScreens.includes(screen)) ?? null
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
            launcherList = preferences.value("launchers", [
                "applications:org.kde.dolphin.desktop",
                "applications:org.kde.konsole.desktop"
            ])
            initialized = true
            Qt.callLater(service.refreshRecent)
            Qt.callLater(service.updateActiveTaskScreenGeometry)
        }
        onLauncherListChanged: {
            if (initialized) {
                preferences.setValue("launchers", launcherList)
                preferences.sync()
            }
            Qt.callLater(service.refreshRecent)
        }
        onActiveTaskChanged: {
            Qt.callLater(service.refreshRecent)
            Qt.callLater(service.updateActiveTaskScreenGeometry)
        }
        onDataChanged: (topLeft, bottomRight, roles) => {
            Qt.callLater(service.refreshRecent)
            if (!roles.length || roles.includes(TaskManager.AbstractTasksModel.ScreenGeometry))
                Qt.callLater(service.updateActiveTaskScreenGeometry)
        }
        onCountChanged: Qt.callLater(service.refreshRecent)
        onModelReset: {
            Qt.callLater(service.refreshRecent)
            Qt.callLater(service.updateActiveTaskScreenGeometry)
        }
        onRowsMoved: Qt.callLater(service.refreshRecent)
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
            onRead: line => { service.indicators = JSON.parse(line) }
        }
    }
}
