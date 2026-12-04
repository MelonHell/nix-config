import qs.design
import QtQuick
import qs.i18n

DockTile {
    id: lastApp
    required property var modelData
    title: modelData.name; icon: modelData.icon; menu: recentMenu
    onActivated: { launchAnimation(); modelData.execute() }
    DockMenu {
        id: recentMenu
        dock: lastApp.dock
        ShellMenuItem {
            text: I18n.strings.pin
            onTriggered: lastApp.dock.taskService.pin(lastApp.modelData.id)
        }
        ShellMenuItem {
            text: I18n.strings.forgetRecent
            onTriggered: lastApp.dock.prefs.forget(lastApp.modelData.id)
        }
    }
}
