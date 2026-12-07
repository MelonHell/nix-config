import qs.design
import QtQuick
import qs.i18n
import qs.settings
import qs.services

DockMenu {
    id: settings

    RadioMenu {
        title: I18n.strings.iconSize
        labels: Array.from(settings.dock.metrics.sizePresets, size => I18n.strings.sizePixels.arg(size))
        current: Array.from(settings.dock.metrics.sizePresets).indexOf(DockPreferences.iconSize)
        onPicked: index => DockPreferences.iconSize = settings.dock.metrics.sizePresets[index]
    }
    RadioMenu {
        title: I18n.strings.visibility
        labels: [I18n.strings.alwaysVisible, I18n.strings.dodgeWindows, I18n.strings.autoHide]
        current: DockPreferences.hideMode
        onPicked: value => DockPreferences.hideMode = value
    }
    ShellMenuItem {
        text: I18n.strings.magnifyIcons
        checkable: true
        checked: DockPreferences.magnify
        onTriggered: DockPreferences.magnify = checked
    }
    ShellMenuItem {
        text: I18n.strings.showRecent
        checkable: true
        checked: DockPreferences.showRecent
        onTriggered: DockPreferences.showRecent = checked
    }
    ShellMenuItem {
        text: I18n.strings.windowPreviews
        checkable: true
        checked: DockPreferences.windowPreviews
        onTriggered: DockPreferences.windowPreviews = checked
    }
    ShellMenuItem {
        text: I18n.strings.minimizedThumbnails
        checkable: true
        checked: DockPreferences.minimizedThumbnails
        onTriggered: DockPreferences.minimizedThumbnails = checked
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
        current: DockPreferences.stackView
        onPicked: value => DockPreferences.stackView = value
    }
    RadioMenu {
        title: I18n.strings.language
        labels: I18n.languages.map(code => I18n.catalogs[code].nativeName)
        current: I18n.languages.indexOf(I18n.language)
        onPicked: index => I18n.selectLanguage(I18n.languages[index])
    }
    ShellMenuItem { text: I18n.strings.addFolder; onTriggered: settings.dock.chooseFolder() }
}
