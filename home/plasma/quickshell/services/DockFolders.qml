import QtCore
import Quickshell

Variants {
    id: folders
    required property DockPreferences preferences
    readonly property string downloads: String(StandardPaths.writableLocation(StandardPaths.DownloadLocation))
    model: preferences.referenceMode ? [] : [downloads, ...preferences.folders, "trash:/"]
    FolderContents {
        required property string modelData
        folderUrl: modelData
        removable: !trash && folderUrl !== folders.downloads
    }

    // Variants retains each folder model by URL when other folders are added or removed.
    // Its instance list is in creation order, while the trash always belongs at the end.
    readonly property ScriptModel ordered: ScriptModel {}
    onInstancesChanged: {
        const byUrl = new Map(instances.map(folder => [folder.folderUrl, folder]))
        ordered.values = model.map(url => byUrl.get(url)).filter(Boolean)
    }

    function add(selected: url) {
        const url = String(selected).replace(/(\/[^/]+)\/$/, "$1")
        if (url && url !== downloads && url !== "trash:/" && !preferences.folders.includes(url))
            preferences.folders = [...preferences.folders, url]
    }
    function remove(url: string) {
        preferences.folders = preferences.folders.filter(folder => folder !== url)
    }
}
