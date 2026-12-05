import QtQuick
import "../../design"

ShellMenu {
    id: branch
    required property var presenter
    required property var nativeMenu
    property var actions: []

    function updateActions() {
        const next = presenter.actions(nativeMenu)
        if (next.length !== actions.length || next.some((action, i) => action !== actions[i]))
            actions = next
    }
    onAboutToShow: {
        presenter.prepare(nativeMenu)
        updateActions()
    }
    onClosed: presenter.closed(nativeMenu)
    Connections {
        target: branch.presenter
        function onItemsChanged(menu) { if (menu === branch.nativeMenu) branch.updateActions() }
    }

    Component { id: divider; ShellMenuSeparator {} }
    Component {
        id: command
        ShellMenuItem {
            id: row
            required property var nativeAction
            text: branch.label(nativeAction?.text || "")
            enabled: !!nativeAction?.enabled && !branch.presenter.separator(nativeAction)
            checkable: !!nativeAction?.checkable
            checked: !!nativeAction?.checked
            shortcutText: branch.presenter.shortcut(nativeAction)
            Connections {
                target: row.nativeAction
                // KDE switches both the label and the shortcut while Shift is held.
                function onChanged() { row.shortcutText = branch.presenter.shortcut(row.nativeAction) }
            }
            onTriggered: nativeAction?.trigger()
        }
    }
    // QAction uses '&' for mnemonics and '&&' for a literal ampersand.
    function label(text) { return text.replace(/&&|&/g, mark => mark === "&&" ? "&" : "") }
    Instantiator {
        model: branch.actions
        delegate: QtObject {
            id: slot
            required property var modelData
            property var item
            property bool isMenu: false
            function insert(index) {
                const sub = branch.presenter.submenu(modelData)
                isMenu = !!sub
                if (sub) {
                    const component = Qt.createComponent(Qt.resolvedUrl("PlasmaMenu.qml"))
                    item = component.createObject(branch, {
                        presenter: branch.presenter, nativeMenu: sub,
                        title: Qt.binding(() => branch.label(slot.modelData?.text || "")),
                        enabled: Qt.binding(() => !!slot.modelData?.enabled)
                    })
                    branch.insertMenu(index, item)
                } else {
                    item = branch.presenter.separator(modelData) && !modelData.text
                        ? divider.createObject(branch.contentItem)
                        : command.createObject(branch.contentItem, {nativeAction: modelData})
                    branch.insertItem(index, item)
                }
            }
        }
        onObjectAdded: (index, slot) => slot.insert(index)
        onObjectRemoved: (index, slot) => {
            if (slot.isMenu) branch.removeMenu(slot.item)
            else branch.removeItem(slot.item)
        }
    }
}
