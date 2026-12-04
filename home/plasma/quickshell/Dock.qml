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
    readonly property int preferredSize: prefs.iconSize
    readonly property int baseSize: {
        const available = (screen.width - 72) / (tileCount + 1)
        let size = Math.min(preferredSize, Math.floor(available))
        while (size > 26 && size + spacingAt(size) > available) --size
        return Math.max(26, size)
    }
    // The Figma desktop and the archive provide two measured sizes of one dock.
    function sizeBlend(size: real): real { return Math.max(0, Math.min(1, (size - 50) / 6)) }
    function spacingAt(size: real): real { return 2 + (26 / 3 - 2) * sizeBlend(size) }
    readonly property real blend: sizeBlend(baseSize)
    readonly property real spacing: spacingAt(baseSize)
    readonly property real artworkBottomInset: 10 + 2 * blend
    readonly property real indicatorBottomInset: 3 - blend
    readonly property real sectionWidth: 20 + 9 * blend
    readonly property real shelfHeight: baseSize + artworkBottomInset + 5 + 3 * blend
    readonly property real pitch: baseSize + spacing
    readonly property var restingLayout: {
        const centers = new Map()
        let width = 0
        // Task delegates can be inserted or moved after the trailing folder delegates exist.
        const items = Array.from(row.visibleChildren).filter(item => item instanceof DockTile || item instanceof Divider)
        items.sort((a, b) => a.Positioner.index - b.Positioner.index)
        for (const item of items) {
            if (item instanceof DockTile) {
                centers.set(item, width + pitch / 2)
                width += pitch + (item.separatorAfter ? sectionWidth : 0)
            } else {
                width += sectionWidth
            }
        }
        return { centers, width }
    }
    readonly property real restingLeft: (width - Math.min(restingLayout.width, width - 22)) / 2 - viewport.contentX
    property real pointerX: 0
    property real magnificationStrength: hover.hovered && prefs.magnify && !hidden ? 1 : 0
    Behavior on magnificationStrength { NumberAnimation { duration: 105; easing.type: Easing.OutCubic } }

    function scaleFor(tile: Item): real {
        const center = restingLayout.centers.get(tile)
        if (center === undefined || magnificationStrength === 0) return 1
        const distance = Math.min(1, Math.abs(pointerX - restingLeft - center) / (2.2 * pitch))
        return 1 + 0.20 * (1 + Math.cos(Math.PI * distance)) * magnificationStrength
    }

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
    }
    HoverHandler {
        id: hover
        parent: dock.contentItem
        blocking: false
        onPointChanged: if (hovered) dock.pointerX = point.position.x
        onHoveredChanged: {
            if (hovered) {
                dock.pointerX = point.position.x
                hideTimer.stop()
                dock.revealed = true
            } else hideTimer.restart()
        }
    }
    Timer { id: hideTimer; interval: 320; onTriggered: dock.revealed = false }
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
            width: Math.min(dock.width - 8, row.width + 8 - 2 * dock.blend)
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
                height: dock.artworkBottomInset + Math.ceil(dock.baseSize * (1 + 0.4 * dock.magnificationStrength))
                Repeater {
                    model: dock.reference ? dock.referenceApps : []
                    ReferenceTile {
                        required property string modelData
                        dock: dockWindow; title: modelData
                        artworkName: modelData.toLowerCase().replace(/ /g, "-")
                        running: ["Finder", "Photos", "Notes", "System Settings"].includes(modelData)
                        menu: settings
                    }
                }
                DockTile {
                    visible: !dockWindow.reference
                    dock: dockWindow; title: qsTr("Приложения")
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
                        required property var modelData
                        dock: dockWindow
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
                        dock: dockWindow; artworkName: modelData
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
                        dock: dockWindow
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
                    dock: dockWindow
                    folderUrl: dockWindow.downloads; title: qsTr("Загрузки")
                }
                Repeater {
                    model: dock.reference ? [] : dock.prefs.folders
                    StackTile {
                        required property string modelData
                        dock: dockWindow
                        folderUrl: modelData; removable: true
                        title: decodeURIComponent(folderUrl.split("/").filter(Boolean).pop() || "/")
                    }
                }
                StackTile {
                    visible: !dockWindow.reference
                    dock: dockWindow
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
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton
            cursorShape: Qt.SizeVerCursor
            preventStealing: true
            property real pressY
            property int startSize
            onPressed: mouse => {
                pressY = mapToGlobal(mouse.x, mouse.y).y
                startSize = dock.baseSize
                dock.hold(1)
            }
            onPositionChanged: mouse => {
                if (!pressed) return
                const delta = pressY - mapToGlobal(mouse.x, mouse.y).y
                dock.prefs.iconSize = Math.max(36, Math.min(72, startSize + Math.round(delta)))
            }
            onReleased: dock.hold(-1)
            onCanceled: dock.hold(-1)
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
