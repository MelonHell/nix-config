import qs.design
import QtQuick
import QtQuick.Controls.Fusion as Controls
import NewUi.Launcher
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
        ShellMenuItem {
            text: I18n.strings.openInDolphin
            onTriggered: tile.folder.openFolder()
        }
        ShellMenuItem {
            visible: tile.folder.trash
            height: visible ? implicitHeight : 0
            enabled: tile.folder.fileCount > 0
            text: I18n.strings.emptyTrashAction
            onTriggered: emptyTrash.item?.open()
        }
        ShellMenuItem {
            visible: tile.folder.removable
            height: visible ? implicitHeight : 0
            text: I18n.strings.removeFolder
            onTriggered: tile.dock.folders.remove(tile.folder.folderUrl)
        }
        ShellMenuItem { text: I18n.strings.addFolder; onTriggered: tile.dock.chooseFolder() }
        ShellMenuItem { text: I18n.strings.dockSettings; onTriggered: tile.dock.configure() }
    }
    Loader {
        id: emptyTrash
        active: tile.folder.trash
        sourceComponent: Controls.Dialog {
            id: confirmEmpty
            implicitWidth: 340
            popupType: Controls.Popup.Window
            // Centre on the screen; the popup coordinates are relative to the dock window.
            parent: tile.dock.contentItem
            x: (tile.dock.width - width) / 2
            y: tile.dock.height - (tile.dock.screen?.height ?? 0) / 2 - height / 2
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
            onAccepted: ApplicationLauncher.run("ktrash6", ["--empty"])
            DockHold { dock: tile.dock; active: confirmEmpty.visible; heldPopup: confirmEmpty }
        }
    }
    FolderPopup { id: stack; owner: tile; folder: tile.folder }
}
