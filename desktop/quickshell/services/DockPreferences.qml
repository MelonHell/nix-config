pragma Singleton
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
    // QSettings cannot tell an empty list from a missing key, so unpinning everything is recorded by the flag.
    property list<string> launchers: []
    property bool launchersSaved: false
    property list<string> history: []
    property list<string> folders: []
    property list<string> separators: []
    property int stackView: DockPreferences.Automatic

    function remember(id: string) {
        if (id && history[0] !== id)
            history = [id, ...history.filter(previous => previous !== id)].slice(0, 40)
    }

    function forget(id: string) { history = history.filter(previous => previous !== id) }
}
