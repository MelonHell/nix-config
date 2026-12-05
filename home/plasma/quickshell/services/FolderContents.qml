import NewUi.Launcher
import org.kde.private.desktopcontainment.folder as Folder
import qs.i18n

Folder.FolderModel {
    required property string folderUrl
    required property bool removable
    readonly property bool trash: folderUrl === "trash:/"
    readonly property string title: trash ? I18n.strings.trash : (removable
        ? decodeURIComponent(folderUrl.split("/").filter(Boolean).pop() || "/") : I18n.strings.downloads)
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

    function openFolder() { ApplicationLauncher.open(url) }
    function activateFile(row: int, fileUrl: url) {
        if (trash) ApplicationLauncher.run("ktrash6", ["--restore", String(fileUrl)])
        else run(row)
    }
    function receive(urls) {
        if (urls.length) ApplicationLauncher.run("kioclient", [trash ? "move" : "copy", ...urls.map(String), folderUrl])
    }
}
