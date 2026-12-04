import QtQuick
import QtQuick.Controls as Controls
import qs.i18n

DockTile {
    id: lastApp
    required property var modelData
    title: modelData.name; icon: modelData.icon; menu: recentMenu
    onActivated: { launchAnimation(); modelData.execute() }
    DockMenu {
        id: recentMenu
        dock: lastApp.dock
        Controls.MenuItem {
            text: I18n.strings.pin
            onTriggered: lastApp.dock.taskService.pin(lastApp.modelData.id)
        }
        Controls.MenuItem {
            text: I18n.strings.forgetRecent
            onTriggered: lastApp.dock.prefs.forget(lastApp.modelData.id)
        }
    }
}
