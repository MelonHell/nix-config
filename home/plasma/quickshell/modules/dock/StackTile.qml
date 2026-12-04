import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import qs.services

DockTile {
    id: tile
    required property FolderContents folder
    title: folder.title
    icon: folder.trash ? (folder.fileCount ? "user-trash-full" : "user-trash")
                       : (folder.removable ? "folder" : "folder-download")
    menu: actions
    onActivated: (button, modifiers) => {
        if (button === Qt.MiddleButton) folder.openFolder()
        else if (stack.visible) stack.close()
        else stack.open()
    }
    acceptsFileDrops: true
    onFilesDropped: urls => folder.receive(urls)

    DockMenu {
        id: actions
        dock: tile.dock
        Controls.MenuItem {
            text: qsTr("Открыть в Dolphin")
            onTriggered: tile.folder.openFolder()
        }
        Controls.MenuItem {
            visible: tile.folder.trash
            height: visible ? implicitHeight : 0
            enabled: tile.folder.fileCount > 0
            text: qsTr("Очистить корзину…")
            onTriggered: confirmEmpty.open()
        }
        Controls.MenuItem {
            visible: tile.folder.removable
            height: visible ? implicitHeight : 0
            text: qsTr("Убрать папку из дока")
            onTriggered: tile.dock.folders.remove(tile.folder.folderUrl)
        }
        Controls.MenuItem { text: qsTr("Добавить папку…"); onTriggered: tile.dock.chooseFolder() }
        Controls.MenuItem { text: qsTr("Настройки дока…"); onTriggered: tile.dock.configure() }
    }
    DockHold { dock: tile.dock; active: confirmEmpty.visible }
    Controls.Dialog {
        id: confirmEmpty
        implicitWidth: 340
        popupType: Controls.Popup.Window
        title: qsTr("Очистить корзину?")
        standardButtons: Controls.Dialog.Yes | Controls.Dialog.Cancel
        contentItem: Controls.Label { text: qsTr("Файлы из корзины будут удалены безвозвратно.") }
        onAccepted: Quickshell.execDetached(["ktrash6", "--empty"])
    }
    FolderPopup { id: stack; owner: tile; folder: tile.folder }
}
