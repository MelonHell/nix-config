import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Wayland
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager

PanelWindow {
    id: dock
    required property TaskManager.TasksModel tasks

    anchors.bottom: true
    margins.bottom: 6
    implicitWidth: Math.min(screen.width, Math.max(24, tasks.count * 50 + 16))
    implicitHeight: 60
    color: "transparent"
    WlrLayershell.namespace: "new-ui-dock"

    Rectangle {
        anchors.fill: parent
        radius: 17
        color: Kirigami.Theme.backgroundColor
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.2)
    }

    ListView {
        id: icons
        anchors.fill: parent
        anchors.margins: 8
        clip: true
        orientation: ListView.Horizontal
        model: dock.tasks
        boundsBehavior: Flickable.StopAtBounds
        Controls.ScrollBar.horizontal: Controls.ScrollBar {}

        delegate: Item {
            id: cell
            required property int index
            required property var model
            readonly property bool pinned: model.IsLauncher || model.HasLauncher
            width: 50
            height: icons.height

            Kirigami.Icon {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 38
                height: 38
                source: cell.model.decoration
            }

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                width: 5
                height: 3
                radius: 1.5
                visible: cell.model.IsWindow
                color: Kirigami.Theme.textColor
            }

            MouseArea {
                id: mouse
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                hoverEnabled: true
                preventStealing: true
                property real startX
                property bool dragging: false

                onPressed: (event) => {
                    startX = mapToItem(icons.contentItem, event.x, event.y).x
                    dragging = false
                }
                onPositionChanged: (event) => {
                    if (pressedButtons & Qt.LeftButton) {
                        const x = mapToItem(icons.contentItem, event.x, event.y).x
                        if (Math.abs(x - startX) >= Qt.styleHints.startDragDistance)
                            dragging = true
                    }
                }
                onReleased: (event) => {
                    if (event.button === Qt.RightButton) {
                        menu.popup()
                    } else if (dragging) {
                        const pos = mapToItem(icons.contentItem, event.x, event.y)
                        const target = icons.indexAt(pos.x, pos.y)
                        if (target >= 0 && target !== cell.index && dock.tasks.move(cell.index, target))
                            dock.tasks.syncLaunchers()
                    } else if (containsMouse) {
                        const task = dock.tasks.makeModelIndex(cell.index)
                        if (cell.model.IsGroupParent) {
                            const active = dock.tasks.activeTask
                            const next = active.parent.row === cell.index ? (active.row + 1) % cell.model.ChildCount : 0
                            dock.tasks.requestActivate(dock.tasks.makeModelIndex(cell.index, next))
                        } else {
                            dock.tasks.requestActivate(task)
                        }
                    }
                }
                Controls.ToolTip.visible: containsMouse && !pressed && !menu.visible
                Controls.ToolTip.delay: 600
                Controls.ToolTip.text: cell.model.AppName || cell.model.display
            }

            Controls.Menu {
                id: menu
                popupType: Controls.Popup.Window
                Controls.MenuItem {
                    text: cell.pinned ? qsTr("Открепить") : qsTr("Закрепить")
                    enabled: !!cell.model.LauncherUrlWithoutIcon.toString()
                    onTriggered: {
                        const url = cell.model.LauncherUrlWithoutIcon
                        if (cell.pinned)
                            dock.tasks.requestRemoveLauncher(url)
                        else
                            dock.tasks.requestAddLauncher(url)
                    }
                }
            }
        }
    }
}
