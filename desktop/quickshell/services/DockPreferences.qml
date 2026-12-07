import QtCore

Settings {
    // Ordinals are persisted in dock.ini.
    enum Visibility { AlwaysVisible, DodgeWindows, AutoHide }
    enum StackView { Automatic, Fan, Grid, List }

    location: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/quickshell/new-ui/dock.ini"
    property int iconSize: 48
    property bool magnify: true
    property bool showRecent: true
    property bool windowPreviews: true
    property bool minimizedThumbnails: true
    property int hideMode: DockPreferences.DodgeWindows
    property list<string> history: []
    property list<string> folders: []
    property list<string> separators: []
    property int stackView: DockPreferences.Automatic

    function restoreLaunchers(): var {
        // The default lets us distinguish a missing key from a legacy @Invalid() empty list.
        const saved = value("launchers", null)
        const marker = value("launchersSaved", false)
        if (marker === true || marker === "true" || saved !== null)
            return typeof saved === "string" ? (saved ? [saved] : []) : (saved ?? [])
        return ["applications:org.kde.dolphin.desktop", "applications:org.kde.konsole.desktop"]
    }

    function saveLaunchers(launchers): void {
        setValue("launchers", launchers)
        setValue("launchersSaved", true)
        sync()
    }

    function remember(id: string) {
        if (id && history[0] !== id)
            history = [id, ...history.filter(previous => previous !== id)].slice(0, 40)
    }

    function forget(id: string) { history = history.filter(previous => previous !== id) }
}
