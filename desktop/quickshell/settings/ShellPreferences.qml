pragma Singleton
import QtQml
import Quickshell
import Quickshell.Io
import "SettingsMigration.mjs" as Migration

// The only writer of the shell's settings. Windows and services read these properties and ask for changes
// with the set* functions. Values the user picks live in config.json, what the shell remembers in dock.json.
Singleton {
    id: preferences
    enum Visibility { AlwaysVisible, DodgeWindows, AutoHide }
    enum StackView { Automatic, Fan, Grid, List }

    readonly property string language: config.language
    readonly property bool highContrast: config.highContrast
    readonly property int iconSize: config.iconSize
    readonly property bool magnify: config.magnify
    readonly property bool showRecent: config.showRecent
    readonly property bool windowPreviews: config.windowPreviews
    readonly property bool minimizedThumbnails: config.minimizedThumbnails
    readonly property int hideMode: choice(Migration.hideModes, config.hideMode, ShellPreferences.DodgeWindows)
    readonly property int stackView: choice(Migration.stackViews, config.stackView, ShellPreferences.Automatic)
    readonly property list<string> launchers: remembered.launchers
    readonly property list<string> history: remembered.history
    readonly property list<string> folders: remembered.folders
    readonly property list<string> separators: remembered.separators

    function setLanguage(value: string) { config.language = value }
    function setHighContrast(value: bool) { config.highContrast = value }
    function setIconSize(value: int) { config.iconSize = value }
    function setMagnify(value: bool) { config.magnify = value }
    function setShowRecent(value: bool) { config.showRecent = value }
    function setWindowPreviews(value: bool) { config.windowPreviews = value }
    function setMinimizedThumbnails(value: bool) { config.minimizedThumbnails = value }
    function setHideMode(value: int) { config.hideMode = Migration.hideModes[value] }
    function setStackView(value: int) { config.stackView = Migration.stackViews[value] }
    function setLaunchers(value: var) { remembered.launchers = value }
    function setFolders(value: var) { remembered.folders = value }
    function setSeparators(value: var) { remembered.separators = value }

    function remember(id: string) {
        if (id && history[0] !== id)
            remembered.history = [id, ...history.filter(previous => previous !== id)].slice(0, 40)
    }

    function forget(id: string) { remembered.history = history.filter(previous => previous !== id) }

    function choice(names: var, name: string, fallback: int): int {
        const index = names.indexOf(name)
        return index < 0 ? fallback : index
    }

    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"
    readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"

    // Each file is written as soon as a property changes: the shell is restarted by every rebuild and can be
    // killed, and the pinned launchers must be on disk by then. The write is synchronous and goes through a rename.
    FileView {
        id: configFile
        path: preferences.configHome + "/sequoia-shell/config.json"
        blockWrites: true
        atomicWrites: true
        printErrors: false
        onAdapterUpdated: writeAdapter()
        JsonAdapter {
            id: config
            property string language: "ru"
            property bool highContrast: false
            property int iconSize: 48
            property bool magnify: true
            property bool showRecent: true
            property bool windowPreviews: true
            property bool minimizedThumbnails: true
            property string hideMode: "dodgeWindows"
            property string stackView: "automatic"
        }
    }

    FileView {
        id: stateFile
        path: preferences.stateHome + "/sequoia-shell/dock.json"
        blockWrites: true
        atomicWrites: true
        printErrors: false
        onAdapterUpdated: writeAdapter()
        JsonAdapter {
            id: remembered
            property list<string> launchers: ["applications:org.kde.dolphin.desktop", "applications:org.kde.konsole.desktop"]
            property list<string> history: []
            property list<string> folders: []
            property list<string> separators: []
        }
    }

    // The old QtCore.Settings files stay where they are, so an older shell can still read them.
    FileView {
        id: legacyShell
        path: preferences.configHome + "/quickshell/new-ui/shell.ini"
        preload: false
        blockLoading: true
        printErrors: false
    }
    FileView {
        id: legacyDock
        path: preferences.configHome + "/quickshell/new-ui/dock.ini"
        preload: false
        blockLoading: true
        printErrors: false
    }

    function importLegacy(file: FileView, adapter: JsonAdapter, values: var) {
        for (const [key, value] of Object.entries(values))
            adapter[key] = value
        file.writeAdapter()
    }

    // A file is read in full before the first window asks for a value.
    Component.onCompleted: {
        configFile.waitForJob()
        stateFile.waitForJob()
        if (configFile.loaded && stateFile.loaded) return
        const legacy = Migration.migrateSettings(legacyShell.text(), legacyDock.text())
        if (!configFile.loaded) importLegacy(configFile, config, legacy.config)
        if (!stateFile.loaded) importLegacy(stateFile, remembered, legacy.state)
    }
}
