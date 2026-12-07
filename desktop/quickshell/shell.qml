//@ pragma UseQApplication
//@ pragma RespectSystemStyle
import QtQml
import Quickshell
import Quickshell.Io
import qs.design
import qs.settings
import qs.modules.dock
import qs.modules.statusbar
import qs.modules.spotlight
import qs.modules.notifications as Notifications
import qs.services

ShellRoot {
    id: shell
    property string lastSpotlightOutput: ""
    Binding { target: Theme; property: "highContrast"; value: ShellPreferences.highContrast }

    // Quickshell 0.3 watches QML imports but skips ES module files.
    FileView {
        path: Quickshell.shellPath("design/Appearance.mjs")
        watchChanges: Quickshell.watchFiles
        onFileChanged: Quickshell.reload(false)
    }

    DockPreferences { id: dockPreferences }
    TaskService { id: sharedTasks; preferences: dockPreferences }
    Binding { target: PopupFocus; property: "taskService"; value: sharedTasks }
    Binding { target: NotificationService; property: "taskService"; value: sharedTasks }
    ApplicationMenu { id: activeApp; taskService: sharedTasks }
    DockFolders { id: sharedFolders; preferences: dockPreferences }
    Notifications.NotificationPopups { taskService: sharedTasks }

    function openSpotlight(output: ShellScreen, mode: string): void {
        if (!output) return
        PopupFocus.forget()
        lastSpotlightOutput = output.name
        spotlight.openOn(output, mode)
    }

    Spotlight {
        id: spotlight
        taskService: sharedTasks
    }

    IpcHandler {
        target: "spotlight"

        function toggleApps(): void {
            if (spotlight.visible) {
                if (spotlight.mode === "apps") spotlight.close()
                else shell.openSpotlight(spotlight.screen, "apps")
                return
            }

            const outputs = sharedTasks.connectedScreens
            const last = outputs.find(output => output.name === shell.lastSpotlightOutput)
            shell.openSpotlight(sharedTasks.activeScreen ?? last ?? outputs[0] ?? null, "apps")
        }
    }

    Variants {
        model: sharedTasks.connectedScreens
        Scope {
            id: display
            required property ShellScreen modelData
            StatusBar {
                screen: display.modelData
                application: activeApp
                onApplicationsRequested: shell.openSpotlight(display.modelData, "apps")
                onSearchRequested: shell.openSpotlight(display.modelData, "search")
            }
            DockWindow {
                screen: display.modelData
                prefs: dockPreferences
                taskService: sharedTasks
                folders: sharedFolders
                onApplicationsRequested: shell.openSpotlight(display.modelData, "apps")
            }
        }
    }
}
