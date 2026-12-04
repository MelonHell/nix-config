//@ pragma UseQApplication
//@ pragma IconTheme WhiteSur-dark
import Quickshell
import qs.modules.dock
import qs.modules.statusbar
import qs.modules.launcher
import qs.modules.notifications as Notifications
import qs.services

ShellRoot {
    DockPreferences { id: dockPreferences }
    TaskService { id: sharedTasks; preferences: dockPreferences }
    ApplicationMenu { id: activeApp; tasks: sharedTasks.tasks }
    DockFolders { id: sharedFolders; preferences: dockPreferences }
    Notifications.NotificationPopups { tasks: sharedTasks.tasks }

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
            StatusBar {
                screen: display.modelData
                application: activeApp
                onApplicationsRequested: launcher.visible = true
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
