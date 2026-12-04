//@ pragma UseQApplication
//@ pragma IconTheme WhiteSur-dark
import Quickshell
import Quickshell.Io
import qs.modules.dock
import qs.modules.launcher
import qs.preview
import qs.services

ShellRoot {
    DockPreferences { id: dockPreferences }
    TaskService { id: sharedTasks; preferences: dockPreferences }
    DockFolders { id: sharedFolders; preferences: dockPreferences }
    DisplayProfile { referenceMode: dockPreferences.referenceMode }

    IpcHandler {
        target: "dock"
        function reference(enabled: bool): void {
            dockPreferences.referenceMode = enabled
            dockPreferences.sync()
        }
    }

    Variants {
        model: Quickshell.screens
        Scope {
            id: display
            required property ShellScreen modelData
            Applications {
                id: launcher
                screen: display.modelData
                taskService: sharedTasks
            }
            DockWindow {
                screen: display.modelData
                prefs: dockPreferences
                taskService: sharedTasks
                folders: sharedFolders
                onApplicationsRequested: launcher.visible = true
            }
        }
    }
}
