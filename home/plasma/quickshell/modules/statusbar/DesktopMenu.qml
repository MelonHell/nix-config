import QtQuick
import QtCore
import Quickshell
import qs.design
import qs.i18n

ShellMenu {
    id: desktopMenu
    required property int section
    title: [I18n.strings.fileMenu, I18n.strings.goMenu, I18n.strings.viewMenu][section]
    signal applicationsRequested()

    readonly property var entries: [
        [[I18n.strings.newWindow, () => Quickshell.execDetached(["dolphin", "--new-window"])]],
        [[I18n.strings.homeFolder, () => Qt.openUrlExternally(StandardPaths.writableLocation(StandardPaths.HomeLocation))],
         [I18n.strings.downloads, () => Qt.openUrlExternally(StandardPaths.writableLocation(StandardPaths.DownloadLocation))],
         [I18n.strings.trash, () => Qt.openUrlExternally("trash:/")],
         [I18n.strings.applications, () => applicationsRequested()]],
        [[I18n.strings.changeWallpaper, () => SystemStatus.settings("kcm_wallpaper")],
         [I18n.strings.displaySettings, () => SystemStatus.settings("kcm_kscreen")]]
    ]
    Repeater {
        model: desktopMenu.entries[desktopMenu.section]
        ShellMenuItem {
            required property var modelData
            text: modelData[0]
            onTriggered: modelData[1]()
        }
    }
}
