import qs.design
import QtQuick
import NewUi.Launcher
import Quickshell
import org.kde.taskmanager as TaskManager
import qs.i18n

DockTile {
    id: tile
    required property int index
    required property var model
    readonly property TaskManager.TasksModel tasks: dock.taskService.tasks
    readonly property var launcher: model.LauncherUrlWithoutIcon
    readonly property bool pinned: model.IsLauncher || model.HasLauncher
    readonly property string desktopId: dock.taskService.desktopId(launcher)
    readonly property var desktop: {
        // The desktop entry cache loads after the task model on session startup.
        DesktopEntries.applications.values
        return DesktopEntries.byId(desktopId)
    }
    readonly property bool group: !!model.IsGroupParent
    readonly property int windows: group ? model.ChildCount : (model.IsWindow ? 1 : 0)
    title: model.AppName || model.display || ""
    icon: model.decoration
    running: windows > 0
    urgent: !!model.IsDemandingAttention
    separatorAfter: pinned && dock.prefs.separators.includes(String(launcher))
    readonly property var indicator: dock.taskService.indicators[desktopId] ?? ({})
    badge: indicator["count-visible"] ? Number(indicator.count || 0) : 0
    progress: indicator["progress-visible"] ? Number(indicator.progress || 0) : -1
    reorderable: true
    previewAvailable: running
    menu: actions
    preview: picker

    function task(child = -1) {
        return child < 0 ? tasks.makeModelIndex(index) : tasks.makeModelIndex(index, child)
    }
    function cycle(direction) {
        if (!group) {
            tasks.requestActivate(task())
            return
        }
        if (!windows) return
        const active = tasks.activeTask
        const next = active.valid && active.parent.valid && active.parent.row === index
            ? (active.row + direction + windows) % windows : 0
        tasks.requestActivate(task(next))
    }
    function publish() {
        if (!running || !dock.screen || !visible) return
        const point = mapToItem(dock.contentItem, 0, 0)
        const rect = Qt.rect(point.x, point.y, width, height)
        for (let i = 0; i < windows; i++)
            tasks.requestPublishDelegateGeometry(group ? task(i) : task(), rect, tile)
    }
    Timer { id: geometryTimer; interval: 60; onTriggered: tile.publish() }
    Connections {
        target: tile.dock
        function onRowLeftChanged() { geometryTimer.restart() }
    }
    onXChanged: geometryTimer.restart()
    onWidthChanged: geometryTimer.restart()
    onWindowsChanged: geometryTimer.restart()
    onGroupChanged: geometryTimer.restart()
    Component.onCompleted: geometryTimer.restart()
    onActivated: (button, modifiers) => {
        if (button === Qt.MiddleButton || (modifiers & Qt.ShiftModifier)) {
            if (model.CanLaunchNewInstance || model.IsLauncher) {
                launchAnimation()
                tasks.requestNewInstance(task())
            }
        } else {
            if (!running) launchAnimation()
            cycle(1)
        }
    }
    onScrolled: direction => cycle(direction)
    acceptsFileDrops: true
    onFilesDropped: urls => tasks.requestOpenUrls(task(), urls)
    onReordered: sceneX => dock.moveTask(index, sceneX)

    DockMenu {
        id: actions
        dock: tile.dock
        ShellMenuItem {
            text: I18n.strings.newWindow
            enabled: tile.model.CanLaunchNewInstance || tile.model.IsLauncher
            onTriggered: tile.tasks.requestNewInstance(tile.task())
        }
        Repeater {
            model: tile.desktop?.actions ?? []
            delegate: ShellMenuItem {
                required property var modelData
                text: modelData.name
                onTriggered: ApplicationLauncher.launch(tile.desktopId, modelData.id)
            }
        }
        ShellMenuItem {
            text: I18n.strings.showWindows.arg(tile.windows)
            enabled: tile.running
            onTriggered: Qt.callLater(() => { picker.grabFocus = true; picker.open() })
        }
        ShellMenuItem {
            text: tile.model.IsMinimized ? I18n.strings.restore : I18n.strings.minimize
            enabled: tile.model.IsMinimizable
            onTriggered: tile.tasks.requestToggleMinimized(tile.task())
        }
        ShellMenuSeparator {}
        ShellMenuItem {
            text: tile.pinned ? I18n.strings.unpin : I18n.strings.pin
            enabled: !!String(tile.launcher || "")
            onTriggered: {
                if (tile.pinned) tile.tasks.requestRemoveLauncher(tile.launcher)
                else tile.tasks.requestAddLauncher(tile.launcher)
            }
        }
        ShellMenuItem {
            text: tile.separatorAfter ? I18n.strings.removeSeparator : I18n.strings.addSeparator
            visible: tile.pinned
            height: visible ? implicitHeight : 0
            onTriggered: {
                const url = String(tile.launcher)
                tile.dock.prefs.separators = tile.separatorAfter
                    ? tile.dock.prefs.separators.filter(value => value !== url) : [...tile.dock.prefs.separators, url]
            }
        }
        ShellMenuItem {
            text: tile.group ? I18n.strings.closeAllWindows : I18n.strings.closeWindow
            enabled: tile.model.IsClosable
            onTriggered: tile.tasks.requestClose(tile.task())
        }
        ShellMenuItem { text: I18n.strings.dockSettings; onTriggered: tile.dock.configure() }
    }

    TaskPreview { id: picker; taskTile: tile }
}
