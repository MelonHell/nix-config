import QtQuick
import QtQuick.Controls as Controls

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
        text: qsTr("Сверка с Sequoia")
        checkable: true
        checked: settings.dock.reference
        onTriggered: settings.dock.prefs.referenceMode = !settings.dock.reference
    }
    Controls.Menu {
        title: qsTr("Размер значков")
        Repeater {
            model: settings.dock.metrics.sizePresets
            Controls.MenuItem {
                required property int modelData
                text: qsTr("%1 пикс.").arg(modelData)
                checkable: true
                checked: settings.dock.prefs.iconSize === modelData
                onTriggered: settings.dock.prefs.iconSize = modelData
            }
        }
    }
    ChoiceMenu {
        title: qsTr("Видимость")
        labels: [qsTr("Всегда показывать"), qsTr("Скрывать при перекрытии окном"), qsTr("Автоматически скрывать")]
        selected: settings.dock.prefs.hideMode
        onPicked: value => settings.dock.prefs.hideMode = value
    }
    Controls.MenuItem {
        text: qsTr("Увеличивать значки")
        checkable: true
        checked: settings.dock.prefs.magnify
        onTriggered: settings.dock.prefs.magnify = checked
    }
    Controls.MenuItem {
        text: qsTr("Показывать недавние")
        checkable: true
        checked: settings.dock.prefs.showRecent
        onTriggered: settings.dock.prefs.showRecent = checked
    }
    Controls.MenuItem {
        text: qsTr("Превью при наведении")
        checkable: true
        checked: settings.dock.prefs.windowPreviews
        onTriggered: settings.dock.prefs.windowPreviews = checked
    }
    ChoiceMenu {
        title: qsTr("Вид папок")
        labels: [qsTr("Автоматически"), qsTr("Веер"), qsTr("Сетка"), qsTr("Список")]
        selected: settings.dock.prefs.stackView
        onPicked: value => settings.dock.prefs.stackView = value
    }
    Controls.MenuItem { text: qsTr("Добавить папку…"); onTriggered: settings.dock.chooseFolder() }
}
