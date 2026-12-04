import QtQuick
import QtQuick.Controls as Controls
import org.kde.taskmanager as TaskManager
import qs.i18n

DockPopup {
    id: picker
    required property TaskTile taskTile
    owner: taskTile
    grabFocus: false
    readonly property int cardWidth: 176
    implicitWidth: Math.min(picker.taskTile.dock.screen.width - 12, Math.min(4, picker.taskTile.windows || 1) * cardWidth + 16)
    implicitHeight: 139
    property var rows: []
    function windowRows() {
        const result = []
        for (let row = 0; row < taskTile.windows; ++row) {
            const index = taskTile.group ? taskTile.task(row) : taskTile.task()
            const ids = taskTile.tasks.data(index, TaskManager.AbstractTasksModel.WinIdList)
            if (ids?.length)
                result.push({ index, uuid: String(ids[0]), title: taskTile.tasks.data(index, Qt.DisplayRole) })
        }
        return result
    }
    function refresh() {
        if (!visible) return
        if (!taskTile.windows) { close(); return }
        const current = windowRows()
        if (current.length !== rows.length || current.some((w, i) => w.uuid !== rows[i].uuid || w.title !== rows[i].title))
            rows = current.map(({uuid, title}) => ({uuid, title}))
    }
    function act(uuid, closeWindow) {
        // An application's rows can move between opening the preview and clicking a card.
        const window = windowRows().find(row => row.uuid === uuid)
        if (!window) return
        close()
        if (closeWindow) taskTile.tasks.requestClose(window.index)
        else taskTile.tasks.requestActivate(window.index)
    }
    onVisibleChanged: {
        if (visible) refresh()
        else { rows = []; grabFocus = false }
    }
    Connections {
        target: picker.taskTile.tasks
        enabled: picker.visible
        function onDataChanged() { Qt.callLater(picker.refresh) }
        function onRowsInserted() { Qt.callLater(picker.refresh) }
        function onRowsRemoved() { Qt.callLater(picker.refresh) }
        function onRowsMoved() { Qt.callLater(picker.refresh) }
        function onModelReset() { Qt.callLater(picker.refresh) }
        function onLayoutChanged() { Qt.callLater(picker.refresh) }
    }
    Timer {
        interval: 360
        running: picker.visible && !picker.grabFocus && !picker.taskTile.hovered && !previewHover.hovered
        onTriggered: picker.close()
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
            width: picker.cardWidth
            height: 120
            WindowThumbnail {
                anchors { fill: parent; bottomMargin: 26; margins: 4 }
                uuid: card.modelData.uuid
                icon: picker.taskTile.icon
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
                text: I18n.strings.closeWindow
                display: Controls.AbstractButton.IconOnly
                onClicked: picker.act(card.modelData.uuid, true)
            }
        }
    }
}
