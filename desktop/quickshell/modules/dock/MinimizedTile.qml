import qs.design
import QtQuick
import qs.i18n
import qs.services
import qs.settings

DockTile {
    id: mini
    required property int index
    required property var model
    readonly property var minimized: TaskService.minimizedTasks
    title: model.display || ""; icon: model.decoration
    artwork: Component {
        WindowThumbnail {
            uuid: String(mini.model.WinIdList?.[0] || "")
            icon: mini.icon
            emblem: true
            // Every stream is a running screencast in KWin; keep one only while its picture can be seen.
            capture: ShellPreferences.minimizedThumbnails && mini.dock.tileInView(mini) && !mini.dock.hidden
        }
    }
    onActivated: minimized.requestActivate(minimized.makeModelIndex(index))
    menu: miniMenu
    DockMenu {
        id: miniMenu
        dock: mini.dock
        ShellMenuItem { text: I18n.strings.restoreWindow; onTriggered: mini.activated(Qt.LeftButton, 0) }
        ShellMenuItem {
            text: I18n.strings.closeWindow; enabled: mini.model.IsClosable
            onTriggered: minimized.requestClose(minimized.makeModelIndex(mini.index))
        }
    }
}
