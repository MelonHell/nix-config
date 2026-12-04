import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import qs.services
import qs.i18n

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
            text: I18n.strings.openInDolphin
            onTriggered: tile.folder.openFolder()
        }
        Controls.MenuItem {
            visible: tile.folder.trash
            height: visible ? implicitHeight : 0
            enabled: tile.folder.fileCount > 0
            text: I18n.strings.emptyTrashAction
            onTriggered: confirmEmpty.open()
        }
        Controls.MenuItem {
            visible: tile.folder.removable
            height: visible ? implicitHeight : 0
            text: I18n.strings.removeFolder
            onTriggered: tile.dock.folders.remove(tile.folder.folderUrl)
        }
        Controls.MenuItem { text: I18n.strings.addFolder; onTriggered: tile.dock.chooseFolder() }
        Controls.MenuItem { text: I18n.strings.dockSettings; onTriggered: tile.dock.configure() }
    }
    DockHold { dock: tile.dock; active: confirmEmpty.visible }
    Controls.Dialog {
        id: confirmEmpty
        implicitWidth: 340
        popupType: Controls.Popup.Window
        title: I18n.strings.emptyTrashTitle
        footer: Controls.DialogButtonBox {
            Controls.Button {
                text: I18n.strings.empty
                Controls.DialogButtonBox.buttonRole: Controls.DialogButtonBox.AcceptRole
            }
            Controls.Button {
                text: I18n.strings.cancel
                Controls.DialogButtonBox.buttonRole: Controls.DialogButtonBox.RejectRole
            }
        }
        contentItem: Controls.Label { text: I18n.strings.emptyTrashWarning }
        onAccepted: Quickshell.execDetached(["ktrash6", "--empty"])
    }
    FolderPopup { id: stack; owner: tile; folder: tile.folder }
}
