//@ pragma UseQApplication
//@ pragma IconTheme WhiteSur-dark
import QtCore
import QtQuick
import Quickshell
import Quickshell.Io
import org.kde.taskmanager as TaskManager

ShellRoot {
    id: root

    Settings {
        id: preferences
        location: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/quickshell/new-ui/dock.ini"
        property int iconSize: 50
        property bool referenceMode: false
        onReferenceModeChanged: displayProfile.schedule()
        property bool magnify: true
        property bool showRecent: true
        property bool windowPreviews: true
        property int hideMode: 0 // Always visible, dodge windows, auto-hide
        property list<string> history: []
        onHistoryChanged: refresh.restart()
        property list<string> folders: []
        property list<string> separators: []
        property int stackView: 0 // Automatic, fan, grid, list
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
            refresh.restart()
        }
        onLauncherListChanged: {
            if (initialized) {
                preferences.setValue("launchers", launcherList)
                preferences.sync()
            }
            refresh.restart()
        }
        onActiveTaskChanged: refresh.restart()
        onDataChanged: refresh.restart()
        onCountChanged: refresh.restart()
        onModelReset: refresh.restart()
    }

    // Keep the last focused applications, including windows opened outside the dock.
    // The desktop ID survives window destruction, logout and launcher reordering.
    property var recentEntries: []
    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { refresh.restart() }
    }
    Timer {
        id: refresh
        interval: 40
        onTriggered: {
            if (!applications.initialized) return
            const roles = TaskManager.AbstractTasksModel
            const desktopId = idx => {
                const url = String(applications.data(idx, roles.LauncherUrlWithoutIcon) || "")
                return url.split("/").pop().replace(/^applications:/, "").replace(/\.desktop$/, "")
            }
            const active = applications.activeTask
            if (active.valid) {
                const id = desktopId(active)
                if (id && DesktopEntries.byId(id) && preferences.history[0] !== id)
                    preferences.history = [id, ...preferences.history.filter(v => v !== id)].slice(0, 40)
            }
            const present = new Set()
            for (let i = 0; i < applications.count; i++)
                present.add(desktopId(applications.makeModelIndex(i)))
            root.recentEntries = preferences.history.filter(id => !present.has(id))
                .map(id => DesktopEntries.byId(id)).filter(Boolean).slice(0, 3)
        }
    }

    Process {
        id: displayProfile
        readonly property string helper: Quickshell.env("NEW_UI_PREVIEW_DISPLAY") || ""
        property bool pending: false
        function schedule() {
            if (helper) { pending = true; displayTimer.restart() }
        }
        onExited: (code, status) => {
            if (code !== 0) console.warn("Preview display setup failed with exit code", code)
            if (pending) displayTimer.restart()
        }
        Component.onCompleted: schedule()
    }
    Timer {
        id: displayTimer
        interval: 120
        onTriggered: {
            if (displayProfile.running || !displayProfile.pending) return
            displayProfile.pending = false
            displayProfile.command = [displayProfile.helper, preferences.referenceMode ? "reference" : "restore"]
            displayProfile.running = true
        }
    }
    Connections {
        target: Quickshell
        function onScreensChanged() { displayProfile.schedule() }
    }

    IpcHandler {
        target: "dock"
        function reference(enabled: bool): void { preferences.referenceMode = enabled; preferences.sync() }
    }
    property var launcherIndicators: ({})
    Process {
        running: true
        command: ["dock-indicators"]
        stdout: SplitParser {
            onRead: line => { root.launcherIndicators = JSON.parse(line) }
        }
    }

    Variants {
        model: Quickshell.screens
        Dock {
            required property ShellScreen modelData
            screen: modelData
            tasks: applications
            prefs: preferences
            indicators: root.launcherIndicators
            recentEntries: root.recentEntries
        }
    }
}
