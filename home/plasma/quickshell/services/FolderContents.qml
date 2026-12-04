import Quickshell
import org.kde.private.desktopcontainment.folder as Folder

Folder.FolderModel {
    required property string folderUrl
    required property bool removable
    readonly property bool trash: folderUrl === "trash:/"
    readonly property string title: trash ? qsTr("Корзина") : (removable
        ? decodeURIComponent(folderUrl.split("/").filter(Boolean).pop() || "/") : qsTr("Загрузки"))
    property int fileCount: 0
    url: folderUrl
    previews: true
    sortMode: 2 // KDirModel.ModifiedTime
    sortDesc: true
    sortDirsFirst: false
    usedByContainment: false
    onRowsInserted: fileCount = rowCount()
    onRowsRemoved: fileCount = rowCount()
    onModelReset: fileCount = rowCount()
    onListingCompleted: fileCount = rowCount()

    function openFolder() { Qt.openUrlExternally(url) }
    function activateFile(row: int, fileUrl: url) {
        if (trash) Quickshell.execDetached(["ktrash6", "--restore", String(fileUrl)])
        else run(row)
    }
    function receive(urls) {
        if (urls.length) Quickshell.execDetached(["kioclient", trash ? "move" : "copy", ...urls.map(String), folderUrl])
    }
}
