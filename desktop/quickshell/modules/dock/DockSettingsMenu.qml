import qs.design
import QtQuick
import qs.i18n
import qs.settings

DockMenu {
    id: settings

    component ChoiceMenu: ShellMenu {
        id: choice
        required property var labels
        required property int selected
        signal picked(int value)
        Repeater {
            model: choice.labels
            ShellMenuItem {
                required property int index
                required property string modelData
                text: modelData
                checkable: true
                checked: choice.selected === index
                onTriggered: choice.picked(index)
            }
        }
    }
    ShellMenu {
        title: I18n.strings.iconSize
        Repeater {
            model: settings.dock.metrics.sizePresets
            ShellMenuItem {
                required property int modelData
                text: I18n.strings.sizePixels.arg(modelData)
                checkable: true
                checked: settings.dock.prefs.iconSize === modelData
                onTriggered: settings.dock.prefs.iconSize = modelData
            }
        }
    }
    ChoiceMenu {
        title: I18n.strings.visibility
        labels: [I18n.strings.alwaysVisible, I18n.strings.dodgeWindows, I18n.strings.autoHide]
        selected: settings.dock.prefs.hideMode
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
    ChoiceMenu {
        title: I18n.strings.folderView
        labels: [I18n.strings.automatic, I18n.strings.fan, I18n.strings.grid, I18n.strings.list]
        selected: settings.dock.prefs.stackView
        onPicked: value => settings.dock.prefs.stackView = value
    }
    ChoiceMenu {
        title: I18n.strings.language
        labels: I18n.languages.map(code => I18n.catalogs[code].nativeName)
        selected: I18n.languages.indexOf(I18n.language)
        onPicked: index => I18n.selectLanguage(I18n.languages[index])
    }
    ShellMenuItem { text: I18n.strings.addFolder; onTriggered: settings.dock.chooseFolder() }
}
