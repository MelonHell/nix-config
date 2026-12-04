import QtQuick
import QtQuick.Controls as Controls
import qs.i18n

DockMenu {
    id: settings

    component ChoiceMenu: Controls.Menu {
        id: choice
        required property var labels
        required property int selected
        signal picked(int value)
        Repeater {
            model: choice.labels
            Controls.MenuItem {
                required property int index
                required property string modelData
                text: modelData
                checkable: true
                checked: choice.selected === index
                onTriggered: choice.picked(index)
            }
        }
    }
    Controls.MenuItem {
        text: I18n.strings.compareSequoia
        checkable: true
        checked: settings.dock.reference
        onTriggered: settings.dock.prefs.referenceMode = !settings.dock.reference
    }
    Controls.Menu {
        title: I18n.strings.iconSize
        Repeater {
            model: settings.dock.metrics.sizePresets
            Controls.MenuItem {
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
    Controls.MenuItem {
        text: I18n.strings.magnifyIcons
        checkable: true
        checked: settings.dock.prefs.magnify
        onTriggered: settings.dock.prefs.magnify = checked
    }
    Controls.MenuItem {
        text: I18n.strings.showRecent
        checkable: true
        checked: settings.dock.prefs.showRecent
        onTriggered: settings.dock.prefs.showRecent = checked
    }
    Controls.MenuItem {
        text: I18n.strings.windowPreviews
        checkable: true
        checked: settings.dock.prefs.windowPreviews
        onTriggered: settings.dock.prefs.windowPreviews = checked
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
    Controls.MenuItem { text: I18n.strings.addFolder; onTriggered: settings.dock.chooseFolder() }
}
