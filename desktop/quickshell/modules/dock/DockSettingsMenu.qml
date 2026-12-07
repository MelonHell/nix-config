import qs.design
import QtQuick
import qs.i18n
import qs.settings

DockMenu {
    id: settings

    RadioMenu {
        title: I18n.strings.iconSize
        labels: Array.from(settings.dock.metrics.sizePresets, size => I18n.strings.sizePixels.arg(size))
        current: Array.from(settings.dock.metrics.sizePresets).indexOf(settings.dock.prefs.iconSize)
        onPicked: index => settings.dock.prefs.iconSize = settings.dock.metrics.sizePresets[index]
    }
    RadioMenu {
        title: I18n.strings.visibility
        labels: [I18n.strings.alwaysVisible, I18n.strings.dodgeWindows, I18n.strings.autoHide]
        current: settings.dock.prefs.hideMode
        onPicked: value => settings.dock.prefs.hideMode = value
    }
    ShellMenuItem {
        text: I18n.strings.magnifyIcons
        checkable: true
        checked: settings.dock.prefs.magnify
        onTriggered: settings.dock.prefs.magnify = checked
    }
    ShellMenuItem {
        text: I18n.strings.showRecent
        checkable: true
        checked: settings.dock.prefs.showRecent
        onTriggered: settings.dock.prefs.showRecent = checked
    }
    ShellMenuItem {
        text: I18n.strings.windowPreviews
        checkable: true
        checked: settings.dock.prefs.windowPreviews
        onTriggered: settings.dock.prefs.windowPreviews = checked
    }
    ShellMenuItem {
        text: I18n.strings.minimizedThumbnails
        checkable: true
        checked: settings.dock.prefs.minimizedThumbnails
        onTriggered: settings.dock.prefs.minimizedThumbnails = checked
    }
    ShellMenuItem {
        text: I18n.strings.highContrast
        checkable: true
        checked: ShellPreferences.highContrast
        onTriggered: {
            ShellPreferences.highContrast = checked
            ShellPreferences.sync()
        }
    }
    RadioMenu {
        title: I18n.strings.folderView
        labels: [I18n.strings.automatic, I18n.strings.fan, I18n.strings.grid, I18n.strings.list]
        current: settings.dock.prefs.stackView
        onPicked: value => settings.dock.prefs.stackView = value
    }
    RadioMenu {
        title: I18n.strings.language
        labels: I18n.languages.map(code => I18n.catalogs[code].nativeName)
        current: I18n.languages.indexOf(I18n.language)
        onPicked: index => I18n.selectLanguage(I18n.languages[index])
    }
    ShellMenuItem { text: I18n.strings.addFolder; onTriggered: settings.dock.chooseFolder() }
}
