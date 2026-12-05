import QtQuick
import qs.design
import qs.i18n

ShellMenu {
    id: layouts
    readonly property var keyboard: SystemStatus.keyboard

    Instantiator {
        model: layouts.keyboard.layoutsList
        delegate: ShellMenuItem {
            required property var modelData
            required property int index
            text: modelData.longName || modelData.displayName || modelData.shortName
            checkable: true
            checked: layouts.keyboard.layout === index
            onTriggered: {
                layouts.keyboard.layout = index
                // Keep the checkmark tied to the layout reported by KDE after the click toggles it.
                checked = Qt.binding(() => layouts.keyboard.layout === index)
            }
        }
        onObjectAdded: (index, item) => layouts.insertItem(index, item)
        onObjectRemoved: (index, item) => layouts.removeItem(item)
    }
    ShellMenuSeparator {
        visible: layouts.keyboard.layoutsList.length > 0
        height: visible ? implicitHeight : 0
    }
    ShellMenuItem {
        text: I18n.strings.keyboardSettings
        onTriggered: SystemStatus.settings("kcm_keyboard")
    }
}
