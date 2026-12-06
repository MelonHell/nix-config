import QtQuick
import Quickshell
import qs.services

QtObject {
    id: source
    required property QtObject populatedMenu
    required property ApplicationMenu application
    required property int nodeId
    required property int generation
    property bool populated: false
    property bool watching: false
    property int openedGeneration: -1
    readonly property var node: application?.entry(nodeId, application.headings)

    readonly property ScriptModel items: ScriptModel {
        objectProp: "identity"
        values: source.populated && source.node ? source.node.children.filter(item => item.visible).map(item =>
            Object.assign({}, item, {identity: item.id + ":" + item.submenu + ":" + item.separator})) : []
    }

    function prepare() {
        populated = true
        if (!watching) {
            watching = true
            openedGeneration = generation
            application?.action("open", nodeId, openedGeneration)
        }
    }
    function close() {
        stopWatching()
        // Qt dismisses the menu before emitting triggered.
        Qt.callLater(() => { if (source && !source.populatedMenu?.visible) source.populated = false })
    }
    function stopWatching() {
        if (watching) {
            watching = false
            application?.action("close", nodeId, openedGeneration)
        }
    }
    Component.onDestruction: stopWatching()

    function submenuKey(entry) { return entry?.submenu ? entry.id : null }
    function createChild(parent, key) {
        const component = Qt.createComponent(Qt.resolvedUrl("DBusMenuAdapter.qml"))
        return component.createObject(parent, {populatedMenu: parent, application, generation, nodeId: key})
    }
    function label(entry) { return entry.text }
    function separator(entry) { return entry.separator }
    function enabled(entry) { return entry.enabled }
    function checkable(entry) { return entry.checkable }
    function checked(entry) { return entry.checked }
    function shortcut(entry) { return entry.shortcut }
    function trigger(entry) { application?.action("click", entry.id, openedGeneration) }
}
