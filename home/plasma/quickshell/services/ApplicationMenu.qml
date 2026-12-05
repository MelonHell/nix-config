import QtQuick
import Quickshell
import Quickshell.Io
import org.kde.taskmanager as Tasks

Scope {
    id: active
    required property Tasks.TasksModel tasks
    property string name
    property string service
    property string path
    property int version: 0
    property var headings: []
    readonly property bool hasWindow: tasks.activeTask.valid

    function update() {
        const index = tasks.activeTask
        const role = Tasks.AbstractTasksModel
        name = index.valid ? String(tasks.data(index, role.AppName) || "") : ""
        const address = index.valid ? String(tasks.data(index, role.ApplicationMenuServiceName) || "") : ""
        const object = index.valid ? String(tasks.data(index, role.ApplicationMenuObjectPath) || "") : ""
        if (address === service && object === path) return
        service = address
        path = object
        headings = []
        version++
        watch()
    }
    function watch() {
        if (bridge.running)
            bridge.write(JSON.stringify({op: "watch", service, path, version}) + "\n")
    }
    function action(op, key, generation) {
        if (bridge.running && generation === version)
            bridge.write(JSON.stringify({op, id: key, version}) + "\n")
    }
    function entry(key, nodes) {
        for (const node of nodes) {
            if (node.id === key) return node
            const nested = entry(key, node.children)
            if (nested) return nested
        }
        return null
    }
    Connections {
        target: active.tasks
        function onActiveTaskChanged() { Qt.callLater(active.update) }
        function onDataChanged() { Qt.callLater(active.update) }
        function onModelReset() { Qt.callLater(active.update) }
    }
    Component.onCompleted: Qt.callLater(update)
    ServiceProcess {
        id: bridge
        command: ["shell-appmenu"]
        stdinEnabled: true
        onStarted: active.watch()
        onExited: {
            active.headings = []
            active.version++
        }
        stdout: SplitParser {
            onRead: line => {
                const data = JSON.parse(line)
                if (data.version === active.version) active.headings = data.menus
            }
        }
    }
}
