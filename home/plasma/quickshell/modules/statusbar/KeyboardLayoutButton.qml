import QtQuick
import qs.design
import qs.i18n

StatusButton {
    id: button
    readonly property var keyboard: SystemStatus.keyboard
    readonly property var current: keyboard.layoutsList[keyboard.layout]

    text: (current?.displayName.trim() || current?.shortName.trim() || "").toUpperCase()
    symbol: text ? "" : "keyboard"
    Accessible.name: current?.longName.trim() || text || I18n.strings.keyboardLayouts
    selected: layouts.visible
    onClicked: openMenu(layouts)

    ShellMenu {
        id: layouts
        Instantiator {
            model: button.keyboard.layoutsList
            delegate: ShellMenuItem {
                required property var modelData
                required property int index
                text: modelData.longName || modelData.displayName || modelData.shortName
                checkable: true
                checked: button.keyboard.layout === index
                onTriggered: {
                    button.keyboard.layout = index
                    // Keep the checkmark tied to the layout reported by KDE after the click toggles it.
                    checked = Qt.binding(() => button.keyboard.layout === index)
                }
            }
            onObjectAdded: (index, item) => layouts.insertItem(index, item)
            onObjectRemoved: (index, item) => layouts.removeItem(item)
        }
        ShellMenuSeparator {
            visible: button.keyboard.layoutsList.length > 0
            height: visible ? implicitHeight : 0
        }
        ShellMenuItem {
            text: I18n.strings.keyboardSettings
            onTriggered: SystemStatus.settings("kcm_keyboard")
        }
    }
}
