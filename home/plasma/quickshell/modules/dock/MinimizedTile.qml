import QtQuick
import QtQuick.Controls as Controls

DockTile {
    id: mini
    required property int index
    required property var model
    readonly property var minimized: dock.taskService.minimizedTasks
    title: model.display || ""; icon: model.decoration
    artwork: Component {
        WindowThumbnail { uuid: String(mini.model.WinIdList?.[0] || ""); icon: mini.icon; emblem: true }
    }
    onActivated: minimized.requestActivate(minimized.makeModelIndex(index))
    menu: miniMenu
    DockMenu {
        id: miniMenu
        dock: mini.dock
        Controls.MenuItem { text: qsTr("Восстановить окно"); onTriggered: mini.activated(Qt.LeftButton, 0) }
        Controls.MenuItem {
            text: qsTr("Закрыть окно"); enabled: mini.model.IsClosable
            onTriggered: minimized.requestClose(minimized.makeModelIndex(mini.index))
        }
    }
}
