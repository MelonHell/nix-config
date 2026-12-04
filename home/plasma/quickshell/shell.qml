import QtCore
import QtQuick
import Quickshell
import org.kde.taskmanager as TaskManager

ShellRoot {
    Settings {
        id: settings
        location: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/quickshell/new-ui/dock.ini"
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
            launcherList = settings.value("launchers", [
                "applications:org.kde.dolphin.desktop",
                "applications:org.kde.konsole.desktop"
            ])
            initialized = true
        }

        onLauncherListChanged: {
            if (initialized) {
                settings.setValue("launchers", launcherList)
                settings.sync()
            }
        }
    }

    Variants {
        model: Quickshell.screens

        Dock {
            required property ShellScreen modelData
            screen: modelData
            tasks: applications
        }
    }
}
