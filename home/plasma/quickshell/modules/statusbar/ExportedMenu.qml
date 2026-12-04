import QtQuick
import Quickshell
import qs.design
import qs.services

ShellMenu {
    id: branch
    property ApplicationMenu application
    property int nodeId: 0
    property int generation: -1
    property var trayHandle: null
    readonly property var node: application?.entry(nodeId, application.headings)
    property bool populated: false
    onAboutToShow: {
        populated = true
        application?.action("open", nodeId, generation)
    }
    // Qt dismisses menus before emitting triggered. Keep the protocol entry and
    // its delegate alive until that click has reached the application.
    onClosed: Qt.callLater(() => { if (!visible) populated = false })

    QsMenuOpener { id: tray; menu: branch.populated ? branch.trayHandle : null }
    // Keep delegates keyed by protocol ID when a live application updates a label or checkmark.
    ScriptModel {
        id: exported
        objectProp: "id"
        values: branch.populated && branch.node ? branch.node.children.filter(item => item.visible) : []
    }
    Component { id: separator; ShellMenuSeparator {} }
    Component { id: action; ShellMenuItem {} }
    Instantiator {
        model: branch.application ? exported : tray.children
        delegate: QtObject {
            id: slot
            required property var modelData
            property var item
            readonly property bool sub: branch.application ? modelData.submenu : modelData.hasChildren
            readonly property bool line: branch.application ? modelData.separator : modelData.isSeparator
            function insert(at) {
                if (sub) {
                    // Resolve child branches lazily, including menus populated by AboutToShow.
                    const component = Qt.createComponent(Qt.resolvedUrl("ExportedMenu.qml"))
                    item = component.createObject(branch, {
                        title: Qt.binding(() => slot.modelData.text),
                        enabled: Qt.binding(() => slot.modelData.enabled),
                        application: branch.application, generation: branch.generation,
                        nodeId: branch.application ? modelData.id : 0,
                        trayHandle: branch.application ? null : modelData
                    })
                    branch.insertMenu(at, item)
                } else {
                    item = line ? separator.createObject(branch.contentItem) : action.createObject(branch.contentItem, {
                        text: Qt.binding(() => slot.modelData.text),
                        enabled: Qt.binding(() => slot.modelData.enabled),
                        checkable: Qt.binding(() => branch.application ? slot.modelData.checkable : !!slot.modelData.buttonType),
                        checked: Qt.binding(() => branch.application ? slot.modelData.checked : slot.modelData.checkState === Qt.Checked),
                        shortcutText: Qt.binding(() => branch.application ? slot.modelData.shortcut : "")
                    })
                    if (!line) item.triggered.connect(() => {
                        if (branch.application) branch.application.action("click", modelData.id, branch.generation)
                        else modelData.triggered()
                    })
                    branch.insertItem(at, item)
                }
            }
        }
        onObjectAdded: (i, slot) => slot.insert(i)
        onObjectRemoved: (i, slot) => {
            if (slot.sub) branch.removeMenu(slot.item)
            else branch.removeItem(slot.item)
        }
    }
}
