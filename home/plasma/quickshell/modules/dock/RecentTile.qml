import QtQuick
import QtQuick.Controls as Controls

DockTile {
    id: lastApp
    required property var modelData
    title: modelData.name; icon: modelData.icon; menu: recentMenu
    onActivated: { launchAnimation(); modelData.execute() }
    DockMenu {
        id: recentMenu
        dock: lastApp.dock
        Controls.MenuItem {
            text: qsTr("Закрепить")
            onTriggered: lastApp.dock.taskService.pin(lastApp.modelData.id)
        }
        Controls.MenuItem {
            text: qsTr("Убрать из недавних")
            onTriggered: lastApp.dock.prefs.forget(lastApp.modelData.id)
        }
    }
}
