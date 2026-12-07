import QtQuick
import Quickshell
import Quickshell.Io
import org.kde.taskmanager as Tasks

Scope {
    id: active
    required property TaskService taskService
    readonly property Tasks.TasksModel tasks: taskService.tasks
    property string name
    property string service
    property string path
    property int version: 0
    property var headings: []
    property bool headingsReady: false
    property QtObject menuOwner: null
    property string menuWindowId: ""
    property var pendingClick: null
    readonly property bool hasWindow: tasks.activeTask.valid || menuWindowId !== "" || pendingClick !== null

    Timer {
        id: clickTimeout
        interval: 2000
        onTriggered: {
            active.pendingClick = null
            active.update()
        }
    }

    function beginMenu(owner: QtObject, windowId: string): string {
        if (menuOwner && menuOwner !== owner) menuOwner.closeMenus()
        menuWindowId = windowId || menuWindowId
        menuOwner = owner
        return menuWindowId
    }

    function endMenu(owner: QtObject): void {
        if (menuOwner !== owner) return
        menuOwner = null
        menuWindowId = ""
        Qt.callLater(update)
    }

    function menuWindow(owner: QtObject): var {
        return menuOwner === owner && menuWindowId ? taskService.windowIndex(menuWindowId) : null
    }

    function clickAfterMenu(key: int, generation: int): void {
        if (!menuWindowId) {
            action("click", key, generation)
            return
        }
        // Some exporters execute commands only when their window has regained focus.
        pendingClick = { key, generation, windowId: menuWindowId }
        clickTimeout.restart()
        Qt.callLater(update)
    }

    function update() {
        const index = tasks.activeTask
        if (menuOwner && taskService.windowId(index) !== menuWindowId) {
            // A layer-shell window can own keyboard focus without becoming an application task.
            if (!index.valid && menuWindowId && taskService.windowIndex(menuWindowId).valid) return
            const owner = menuOwner
            owner.closeMenus()
            endMenu(owner)
        }
        if (pendingClick && !index.valid && taskService.windowIndex(pendingClick.windowId).valid) return
        const role = Tasks.AbstractTasksModel
        const address = index.valid ? String(tasks.data(index, role.ApplicationMenuServiceName) || "") : ""
        const object = index.valid ? String(tasks.data(index, role.ApplicationMenuObjectPath) || "") : ""
        if (pendingClick && !menuOwner) {
            const click = pendingClick
            pendingClick = null
            clickTimeout.stop()
            if (taskService.windowId(index) === click.windowId && address === service && object === path)
                Qt.callLater(() => action("click", click.key, click.generation))
        }
        name = index.valid ? String(tasks.data(index, role.AppName) || "") : ""
        if (address === service && object === path) return
        service = address
        path = object
        headings = []
        headingsReady = false
        version++
        watch()
    }
    function watch() {
        if (bridge.running)
            bridge.write(JSON.stringify({op: "watch", service, path, version}) + "\n")
    }
    function action(op, key, generation) {
        if (bridge.running && headingsReady && generation === version)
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
        function onDataChanged(first, last, roles) {
            const relevant = Tasks.AbstractTasksModel
            if (!roles.length || roles.some(role => [relevant.AppName, relevant.WinIdList,
                    relevant.ApplicationMenuServiceName, relevant.ApplicationMenuObjectPath].includes(role)))
                Qt.callLater(active.update)
        }
        function onRowsRemoved() { Qt.callLater(active.update) }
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
            active.headingsReady = false
            active.version++
        }
        stdout: SplitParser {
            onRead: line => {
                try {
                    const data = JSON.parse(line)
                    if (!data || !Array.isArray(data.menus) || typeof data.ready !== "boolean")
                        throw new Error("invalid menu snapshot")
                    if (data.version === active.version) {
                        active.headingsReady = data.ready
                        active.headings = data.menus
                    }
                } catch (error) {
                    console.warn("Application menu: invalid helper output", error)
                }
            }
        }
    }
}
