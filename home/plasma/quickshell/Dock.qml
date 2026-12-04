import QtCore
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Dialogs as Dialogs
import Quickshell
import Quickshell.Wayland
import org.kde.taskmanager as TaskManager

PanelWindow {
    id: dock
    required property TaskManager.TasksModel tasks
    required property var prefs
    required property var recentEntries
    required property var indicators

    readonly property bool reference: prefs.referenceMode
    readonly property var referenceApps: ["Finder", "Launchpad", "Safari", "Messages", "Mail", "Maps",
        "Photos", "FaceTime", "Calendar", "Contacts", "Reminders", "Notes", "Freeform", "TV", "Music",
        "News", "App Store", "System Settings"]
    readonly property var recent: !reference && prefs.showRecent ? recentEntries : []
    readonly property string downloads: String(StandardPaths.writableLocation(StandardPaths.DownloadLocation))
    readonly property int tileCount: reference ? 20 : 3 + tasks.count + recent.length + minimized.count + prefs.folders.length
    // Dark Multicolor was captured at a different Dock size than the Figma desktop.
    readonly property real spacing: reference ? 26 / 3 : 2
    readonly property int preferredSize: reference ? 56 : prefs.iconSize
    readonly property int artworkBottomInset: reference ? 12 : 10
    readonly property int indicatorBottomInset: reference ? 2 : 3
    readonly property int sectionWidth: reference ? 29 : 22 - spacing
    readonly property int baseSize: Math.max(26, Math.min(preferredSize,
        Math.floor((screen.width - 72) / (tileCount + 1) - spacing)))
    readonly property int shelfHeight: baseSize + artworkBottomInset + (reference ? 8 : 5)
    property real hoverSlot: -10
    property int openPopups: 0
    property bool revealed: false
    readonly property bool hidden: !reference && prefs.hideMode !== 0 && !revealed && openPopups === 0
        && (prefs.hideMode === 2 || overlap.count > 0)
    function hold(change) { openPopups = Math.max(0, openPopups + change) }
    function configure() { settings.popup(plate, (plate.width - settings.implicitWidth) / 2, -settings.implicitHeight - 4) }
    function chooseFolder() { foldersDialog.open() }
    function moveTask(from, sceneX) {
        for (let i = 0; i < taskItems.count; i++) {
            const target = taskItems.itemAt(i)
            if (!target) continue
            const left = target.mapToGlobal(0, 0).x
            if (sceneX >= left && sceneX < left + target.width) {
                if (from !== i && tasks.move(from, i)) tasks.syncLaunchers()
                return
            }
        }
    }

    anchors { left: true; right: true; bottom: true }
    implicitHeight: Math.ceil(preferredSize * 1.5) + 38
    exclusiveZone: reference || prefs.hideMode === 0 ? shelfHeight + 5 : 0
    color: "transparent"
    WlrLayershell.namespace: "new-ui-dock"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    mask: Region { item: hitArea }
    BackgroundEffect.blurRegion: plate.blurMask

    TaskManager.TasksModel {
        id: overlap
        filterByCurrentVirtualDesktop: true
        filterMinimized: true
        filterByRegion: TaskManager.RegionFilterMode.Intersect
        regionGeometry: Qt.rect(dock.screen.x + Math.round((dock.width - plate.width) / 2),
            dock.screen.y + dock.screen.height - dock.shelfHeight - 5, plate.width, dock.shelfHeight)
    }
    TaskManager.TasksModel {
        id: minimized
        groupMode: TaskManager.TasksModel.GroupDisabled
        filterNotMinimized: true
    }

    Item {
        id: hitArea
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: plate.width
        height: dock.hidden ? 2 : Math.max(dock.shelfHeight + 5, row.height + 5)
        HoverHandler {
            id: hover
            onHoveredChanged: {
                if (hovered) { hideTimer.stop(); dock.revealed = true }
                else hideTimer.restart()
            }
        }
        Timer { id: hideTimer; interval: 320; onTriggered: dock.revealed = false }
    }
    Item {
        id: shelf
        width: parent.width
        height: parent.height
        y: dock.hidden ? height : 0
        Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        DockSurface {
            id: plate
            windowY: shelf.y + y
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 5 }
            width: Math.min(dock.width - 8, row.width + (dock.reference ? 6 : 10 - dock.spacing))
            height: dock.shelfHeight
            TapHandler {
                acceptedButtons: Qt.RightButton
                onTapped: dock.configure()
            }
        }
        Flickable {
            id: viewport
            anchors { horizontalCenter: plate.horizontalCenter; bottom: plate.bottom }
            width: Math.min(row.width, dock.width - 22)
            height: dock.implicitHeight - 8
            contentWidth: row.width
            contentHeight: height
            clip: true
            interactive: contentWidth > width
            boundsBehavior: Flickable.StopAtBounds
            Row {
                id: row
                anchors.bottom: parent.bottom
                height: dock.artworkBottomInset + (dock.hoverSlot > -5 && dock.prefs.magnify
                    ? Math.ceil(dock.baseSize * 1.4) : dock.baseSize)
                Repeater {
                    model: dock.reference ? dock.referenceApps : []
                    ReferenceTile {
                        required property int index
                        required property string modelData
                        dock: dockWindow; slot: index; title: modelData
                        artworkName: modelData.toLowerCase().replace(/ /g, "-")
                        running: ["Finder", "Photos", "Notes", "System Settings"].includes(modelData)
                        menu: settings
                    }
                }
                DockTile {
                    visible: !dockWindow.reference
                    dock: dockWindow; slot: 0; title: qsTr("Приложения")
                    icon: "view-app-grid"; menu: settings
                    onActivated: apps.visible = true
                }
                Repeater {
                    id: taskItems
                    model: dock.reference ? null : dock.tasks
                    TaskTile { dock: dockWindow }
                }
                Divider { visible: dock.recent.length > 0 }
                Repeater {
                    model: dock.recent
                    DockTile {
                        id: lastApp
                        required property int index
                        required property var modelData
                        dock: dockWindow; slot: 1 + taskItems.count + index
                        title: modelData.name; icon: modelData.icon; menu: recentMenu
                        onActivated: { launchAnimation(); modelData.execute() }
                        Controls.Menu {
                            id: recentMenu
                            popupType: Controls.Popup.Window
                            onVisibleChanged: dockWindow.hold(visible ? 1 : -1)
                            Controls.MenuItem {
                                text: qsTr("Закрепить")
                                onTriggered: dockWindow.tasks.requestAddLauncher("applications:" + lastApp.modelData.id + ".desktop")
                            }
                            Controls.MenuItem {
                                text: qsTr("Убрать из недавних")
                                onTriggered: dockWindow.prefs.history = dockWindow.prefs.history.filter(id => id !== lastApp.modelData.id)
                            }
                        }
                    }
                }
                Divider {}
                Repeater {
                    model: dock.reference ? ["downloads", "trash"] : []
                    ReferenceTile {
                        required property int index
                        required property string modelData
                        dock: dockWindow; slot: 18 + index; artworkName: modelData
                        title: index === 0 ? qsTr("Загрузки") : qsTr("Корзина")
                        menu: settings
                    }
                }
                Repeater {
                    model: dock.reference ? null : minimized
                    DockTile {
                        id: mini
                        required property int index
                        required property var model
                        dock: dockWindow; slot: 1 + taskItems.count + dockWindow.recent.length + index
                        title: model.display || ""; icon: model.decoration
                        artwork: Component {
                            WindowThumbnail { uuid: String(mini.model.WinIdList?.[0] || ""); icon: mini.icon; emblem: true }
                        }
                        onActivated: minimized.requestActivate(minimized.makeModelIndex(index))
                        menu: miniMenu
                        Controls.Menu {
                            id: miniMenu
                            popupType: Controls.Popup.Window
                            onVisibleChanged: dockWindow.hold(visible ? 1 : -1)
                            Controls.MenuItem { text: qsTr("Восстановить окно"); onTriggered: mini.activated(Qt.LeftButton, 0) }
                            Controls.MenuItem {
                                text: qsTr("Закрыть окно"); enabled: mini.model.IsClosable
                                onTriggered: minimized.requestClose(minimized.makeModelIndex(mini.index))
                            }
                        }
                    }
                }
                StackTile {
                    visible: !dockWindow.reference
                    dock: dockWindow; slot: dockWindow.tileCount - dockWindow.prefs.folders.length - 2
                    folderUrl: dockWindow.downloads; title: qsTr("Загрузки")
                }
                Repeater {
                    model: dock.reference ? [] : dock.prefs.folders
                    StackTile {
                        required property int index
                        required property string modelData
                        dock: dockWindow; slot: dockWindow.tileCount - dockWindow.prefs.folders.length - 1 + index
                        folderUrl: modelData; removable: true
                        title: decodeURIComponent(folderUrl.split("/").filter(Boolean).pop() || "/")
                    }
                }
                StackTile {
                    visible: !dockWindow.reference
                    dock: dockWindow; slot: dockWindow.tileCount - 1
                    title: qsTr("Корзина"); trash: true; folderUrl: "trash:/"
                }
            }
        }
    }
    // Delegates also expose a property named dock.
    readonly property var dockWindow: dock
    component Divider: Item {
        anchors.bottom: parent.bottom
        width: dock.sectionWidth; height: dock.shelfHeight
        DockSeparator {
            anchors.horizontalCenter: parent.horizontalCenter
            y: dock.shelfHeight * 9 / 64
            shelfHeight: dock.shelfHeight
        }
        TapHandler { acceptedButtons: Qt.RightButton; onTapped: dock.configure() }
    }

    Applications { id: apps; screen: dock.screen; tasks: dock.tasks }
    Dialogs.FolderDialog {
        id: foldersDialog
        title: qsTr("Добавить папку в док")
        onAccepted: {
            const url = String(selectedFolder).replace(/\/$/, "")
            if (url && url !== dock.downloads && !dock.prefs.folders.includes(url))
                dock.prefs.folders = [...dock.prefs.folders, url]
        }
    }
    Controls.Menu {
        id: settings
        popupType: Controls.Popup.Window
        onVisibleChanged: dock.hold(visible ? 1 : -1)
        Controls.MenuItem {
            text: qsTr("Сверка с Sequoia")
            checkable: true
            checked: dock.reference
            onTriggered: dock.prefs.referenceMode = !dock.reference
        }
        Controls.Menu {
            title: qsTr("Размер значков")
            Repeater {
                model: [36, 48, 50, 56, 64, 72]
                Controls.MenuItem {
                    required property int modelData
                    text: qsTr("%1 пикс.").arg(modelData); checkable: true; checked: dock.prefs.iconSize === modelData
                    onTriggered: dock.prefs.iconSize = modelData
                }
            }
        }
        Controls.Menu {
            title: qsTr("Видимость")
            Repeater {
                model: [qsTr("Всегда показывать"), qsTr("Скрывать при перекрытии окном"), qsTr("Автоматически скрывать")]
                Controls.MenuItem {
                    required property int index; required property string modelData
                    text: modelData; checkable: true; checked: dock.prefs.hideMode === index
                    onTriggered: dock.prefs.hideMode = index
                }
            }
        }
        Controls.MenuItem { text: qsTr("Увеличивать значки"); checkable: true; checked: dock.prefs.magnify; onTriggered: dock.prefs.magnify = !dock.prefs.magnify }
        Controls.MenuItem { text: qsTr("Показывать недавние"); checkable: true; checked: dock.prefs.showRecent; onTriggered: dock.prefs.showRecent = !dock.prefs.showRecent }
        Controls.MenuItem { text: qsTr("Превью при наведении"); checkable: true; checked: dock.prefs.windowPreviews; onTriggered: dock.prefs.windowPreviews = !dock.prefs.windowPreviews }
        Controls.Menu {
            title: qsTr("Вид папок")
            Repeater {
                model: [qsTr("Автоматически"), qsTr("Веер"), qsTr("Сетка"), qsTr("Список")]
                Controls.MenuItem {
                    required property int index; required property string modelData
                    text: modelData; checkable: true; checked: dock.prefs.stackView === index
                    onTriggered: dock.prefs.stackView = index
                }
            }
        }
        Controls.MenuItem { text: qsTr("Добавить папку…"); onTriggered: dock.chooseFolder() }
    }
}
