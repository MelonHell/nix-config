import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import org.kde.kirigami as Kirigami
import org.kde.private.desktopcontainment.folder as Folder

DockTile {
    id: tile
    readonly property var parentTile: tile
    required property string folderUrl
    property bool trash: false
    property bool removable: false
    property int fileCount: 0
    readonly property bool fan: !trash && fileCount > 0 && (dock.prefs.stackView === 1 ||
        (dock.prefs.stackView === 0 && fileCount <= 6))
    readonly property bool asGrid: !fan && dock.prefs.stackView !== 3
    icon: trash ? (fileCount ? "user-trash-full" : "user-trash") :
        (removable ? "folder" : "folder-download")
    menu: actions
    onActivated: (button, modifiers) => {
        if (button === Qt.MiddleButton) Qt.openUrlExternally(folderUrl)
        else if (stack.visible) stack.close()
        else stack.open()
    }
    onFilesDropped: urls => {
        if (urls.length)
            Quickshell.execDetached(["kioclient", trash ? "move" : "copy", ...urls.map(String), folderUrl])
    }
    Folder.FolderModel {
        id: files
        url: tile.folderUrl
        previews: true
        sortMode: 2 // KDirModel.ModifiedTime
        sortDesc: true
        sortDirsFirst: false
        usedByContainment: false
        onRowsInserted: tile.fileCount = rowCount()
        onRowsRemoved: tile.fileCount = rowCount()
        onModelReset: tile.fileCount = rowCount()
        onListingCompleted: tile.fileCount = rowCount()
    }
    Controls.Menu {
        id: actions
        popupType: Controls.Popup.Window
        onVisibleChanged: tile.dock.hold(visible ? 1 : -1)
        Controls.MenuItem {
            text: qsTr("Открыть в Dolphin")
            onTriggered: Qt.openUrlExternally(tile.folderUrl)
        }
        Controls.MenuItem {
            visible: tile.trash
            height: visible ? implicitHeight : 0
            enabled: tile.fileCount > 0
            text: qsTr("Очистить корзину…")
            onTriggered: confirmEmpty.open()
        }
        Controls.MenuItem {
            visible: tile.removable
            height: visible ? implicitHeight : 0
            text: qsTr("Убрать папку из дока")
            onTriggered: tile.dock.prefs.folders = tile.dock.prefs.folders.filter(url => url !== tile.folderUrl)
        }
        Controls.MenuItem { text: qsTr("Добавить папку…"); onTriggered: tile.dock.chooseFolder() }
        Controls.MenuItem { text: qsTr("Настройки дока…"); onTriggered: tile.dock.configure() }
    }
    Controls.Dialog {
        id: confirmEmpty
        implicitWidth: 340
        popupType: Controls.Popup.Window
        title: qsTr("Очистить корзину?")
        standardButtons: Controls.Dialog.Yes | Controls.Dialog.Cancel
        contentItem: Controls.Label { text: qsTr("Файлы из корзины будут удалены безвозвратно.") }
        onAccepted: Quickshell.execDetached(["ktrash6", "--empty"])
    }
    DockPopup {
        id: stack
        tile: parentTile
        grabFocus: true
        implicitWidth: Math.min(tile.dock.screen.width - 16, grid.cellWidth * (tile.asGrid ? 4 : 1) + 24)
        implicitHeight: Math.min(tile.dock.screen.height * 0.65, Math.max(92, grid.cellHeight *
            Math.ceil(tile.fileCount / (tile.asGrid ? 4 : 1))) + 60)
        onVisibleChanged: tile.dock.hold(visible ? 1 : -1)
        Column {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 4
            Row {
                width: parent.width
                Controls.Label {
                    width: parent.width - openFolder.width
                    anchors.verticalCenter: parent.verticalCenter
                    text: tile.title; font.bold: true; elide: Text.ElideRight
                }
                Controls.ToolButton {
                    id: openFolder; text: qsTr("Открыть в Dolphin")
                    onClicked: { stack.close(); Qt.openUrlExternally(tile.folderUrl) }
                }
            }
            GridView {
                id: grid
                width: parent.width
                height: parent.height - y
                clip: true
                cellWidth: tile.asGrid ? 96 : 292
                cellHeight: tile.asGrid ? 86 : (tile.fan ? 56 : 42)
                verticalLayoutDirection: tile.fan ? GridView.BottomToTop : GridView.TopToBottom
                model: files
                Controls.ScrollBar.vertical: Controls.ScrollBar {}
                Controls.Label {
                    anchors.centerIn: parent
                    visible: tile.fileCount === 0
                    text: files.errorString || (tile.trash ? qsTr("Корзина пуста") : qsTr("Папка пуста"))
                }
                delegate: Controls.ItemDelegate {
                    id: file
                    required property int index
                    required property var model
                    required property var decoration
                    width: grid.cellWidth - 4; height: grid.cellHeight - 2
                    text: model.display
                    leftPadding: tile.fan ? 14 + Math.min(36, index * index) : 6
                    rightPadding: tile.fan ? 22 - Math.min(18, index * 2) : 6
                    background: Rectangle { radius: 8; color: file.hovered || file.activeFocus ? "#554f667f" : "transparent" }
                    onClicked: {
                        stack.close()
                        if (tile.trash) {
                            Quickshell.execDetached(["ktrash6", "--restore", String(model.url)])
                        } else files.run(index)
                    }
                    Controls.ToolTip.visible: hovered
                    Controls.ToolTip.text: tile.trash ? qsTr("Восстановить %1").arg(model.display) : model.display
                    contentItem: Item {
                        Kirigami.Icon {
                            id: fileIcon
                            anchors.horizontalCenter: tile.asGrid ? parent.horizontalCenter : undefined
                            anchors.verticalCenter: !tile.asGrid ? parent.verticalCenter : undefined
                            anchors.right: tile.fan ? parent.right : undefined
                            rotation: tile.fan ? Math.min(12, file.index * 2) : 0
                            width: tile.asGrid || tile.fan ? 42 : 28; height: width
                            source: file.decoration
                        }
                        Controls.Label {
                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                            anchors.leftMargin: tile.asGrid || tile.fan ? 0 : 37
                            anchors.rightMargin: tile.fan ? 50 : 0
                            height: tile.asGrid ? 25 : parent.height
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: tile.asGrid ? Text.AlignHCenter : (tile.fan ? Text.AlignRight : Text.AlignLeft)
                            elide: Text.ElideMiddle
                            text: file.model.display
                        }
                    }
                }
            }
        }
    }
}
