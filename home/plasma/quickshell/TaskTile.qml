import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import org.kde.taskmanager as TaskManager

DockTile {
    id: tile
    required property int index
    required property var model
    readonly property var tasks: dock.tasks
    readonly property var launcher: model.LauncherUrlWithoutIcon
    readonly property bool pinned: model.IsLauncher || model.HasLauncher
    readonly property string desktopId: String(launcher || "").split("/").pop()
        .replace(/^applications:/, "").replace(/\.desktop$/, "")
    readonly property var desktop: {
        // The desktop entry cache loads after the task model on session startup.
        DesktopEntries.applications.values
        return DesktopEntries.byId(desktopId)
    }
    readonly property bool group: !!model.IsGroupParent
    readonly property int windows: group ? model.ChildCount : (model.IsWindow ? 1 : 0)
    readonly property var parentTile: tile
    slot: index + 1
    title: model.AppName || model.display || ""
    icon: model.decoration
    running: windows > 0
    urgent: !!model.IsDemandingAttention
    separatorAfter: pinned && dock.prefs.separators.includes(String(launcher))
    readonly property var indicator: dock.indicators[desktopId] ?? ({})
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
    onFilesDropped: urls => tasks.requestOpenUrls(task(), urls)
    onReordered: sceneX => dock.moveTask(index, sceneX)

    Controls.Menu {
        id: actions
        popupType: Controls.Popup.Window
        onVisibleChanged: tile.dock.hold(visible ? 1 : -1)
        Controls.MenuItem {
            text: qsTr("Новое окно")
            enabled: tile.model.CanLaunchNewInstance || tile.model.IsLauncher
            onTriggered: tile.tasks.requestNewInstance(tile.task())
        }
        Repeater {
            model: tile.desktop?.actions ?? []
            delegate: Controls.MenuItem {
                required property var modelData
                text: modelData.name
                onTriggered: modelData.execute()
            }
        }
        Controls.MenuItem {
            text: qsTr("Показать окна (%1)").arg(tile.windows)
            enabled: tile.running
            onTriggered: Qt.callLater(() => { picker.grabFocus = true; picker.open() })
        }
        Controls.MenuItem {
            text: tile.model.IsMinimized ? qsTr("Восстановить") : qsTr("Свернуть")
            enabled: tile.model.IsMinimizable
            onTriggered: tile.tasks.requestToggleMinimized(tile.task())
        }
        Controls.MenuSeparator {}
        Controls.MenuItem {
            text: tile.pinned ? qsTr("Открепить") : qsTr("Закрепить")
            enabled: !!String(tile.launcher || "")
            onTriggered: {
                if (tile.pinned) tile.tasks.requestRemoveLauncher(tile.launcher)
                else tile.tasks.requestAddLauncher(tile.launcher)
            }
        }
        Controls.MenuItem {
            text: tile.separatorAfter ? qsTr("Убрать разделитель") : qsTr("Добавить разделитель справа")
            visible: tile.pinned
            height: visible ? implicitHeight : 0
            onTriggered: {
                const url = String(tile.launcher)
                tile.dock.prefs.separators = tile.separatorAfter
                    ? tile.dock.prefs.separators.filter(value => value !== url) : [...tile.dock.prefs.separators, url]
            }
        }
        Controls.MenuItem {
            text: tile.group ? qsTr("Закрыть все окна") : qsTr("Закрыть окно")
            enabled: tile.model.IsClosable
            onTriggered: tile.tasks.requestClose(tile.task())
        }
        Controls.MenuItem { text: qsTr("Настройки дока…"); onTriggered: tile.dock.configure() }
    }

    DockPopup {
        id: picker
        tile: parentTile
        grabFocus: false
        implicitWidth: Math.min(tile.dock.screen.width - 12, Math.min(4, tile.windows || 1) * 176 + 16)
        implicitHeight: 139
        property var rows: []
        function windowRows() {
            let result = []
            for (let i = 0; i < tile.windows; i++) {
                const idx = tile.group ? tile.task(i) : tile.task()
                const ids = tile.tasks.data(idx, TaskManager.AbstractTasksModel.WinIdList)
                if (ids?.length) result.push({uuid: String(ids[0]), title: tile.tasks.data(idx, Qt.DisplayRole)})
            }
            return result
        }
        function act(uuid, close) {
            const i = windowRows().findIndex(w => w.uuid === uuid)
            if (i < 0) return
            const idx = tile.group ? tile.task(i) : tile.task()
            picker.close()
            if (close) tile.tasks.requestClose(idx)
            else tile.tasks.requestActivate(idx)
        }
        onVisibleChanged: {
            tile.dock.hold(visible ? 1 : -1)
            if (visible) { rows = windowRows(); leave.restart() }
            else { rows = []; grabFocus = false }
        }
        Timer {
            id: leave
            interval: 360
            repeat: true
            onTriggered: {
                if (!picker.visible) {
                    stop()
                    return
                }
                if (!tile.windows || (!picker.grabFocus && !previewHover.hovered && Math.abs(tile.dock.hoverSlot - tile.slot) > 0.5)) {
                    picker.close()
                    return
                }
                const current = picker.windowRows()
                if (current.length !== picker.rows.length || current.some((w, i) =>
                    w.uuid !== picker.rows[i].uuid || w.title !== picker.rows[i].title))
                    picker.rows = current
            }
        }
        ListView {
            anchors.fill: parent
            anchors.margins: 8
            clip: true
            orientation: ListView.Horizontal
            model: picker.rows
            HoverHandler { id: previewHover }
            Controls.ScrollBar.horizontal: Controls.ScrollBar {}
            delegate: Item {
                id: card
                required property var modelData
                width: 176; height: 120
                WindowThumbnail {
                    anchors { fill: parent; bottomMargin: 26; margins: 4 }
                    uuid: card.modelData.uuid
                    icon: tile.icon
                }
                Controls.Label {
                    anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 4 }
                    text: card.modelData.title
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                }
                TapHandler { onTapped: picker.act(card.modelData.uuid, false) }
                Controls.ToolButton {
                    anchors.right: parent.right
                    icon.name: "window-close"
                    text: qsTr("Закрыть окно")
                    display: Controls.AbstractButton.IconOnly
                    onClicked: picker.act(card.modelData.uuid, true)
                }
            }
        }
    }
}
