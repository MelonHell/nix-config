import QtQuick
import QtQuick.Dialogs as Dialogs
import Quickshell
import Quickshell.Wayland
import org.kde.taskmanager as TaskManager
import qs.design
import qs.preview
import qs.services
import qs.i18n

PanelWindow {
    id: panel
    required property DockPreferences prefs
    required property TaskService taskService
    required property DockFolders folders
    signal applicationsRequested()

    readonly property bool reference: prefs.referenceMode
    readonly property bool showRecent: !reference && prefs.showRecent && taskService.recentEntries.values.length > 0
    readonly property var layoutItems: {
        const items = Array.from(row.visibleChildren).filter(item => item instanceof DockTile || item instanceof ResizeHandle)
        // A task delegate can be inserted or moved after the folder delegates already exist.
        return items.sort((a, b) => a.Positioner.index - b.Positioner.index)
    }
    readonly property DockMetrics metrics: DockMetrics {
        preferredSize: panel.prefs.iconSize
        screenWidth: panel.screen.width
        tileCount: panel.layoutItems.filter(item => item instanceof DockTile).length
        sectionCount: panel.layoutItems.filter(item => item instanceof ResizeHandle || item.separatorAfter).length
    }

    readonly property var restingLayout: {
        const centers = new Map()
        let width = 0
        for (const item of layoutItems) {
            if (item instanceof DockTile) {
                centers.set(item, width + metrics.pitch / 2)
                width += metrics.pitch + (item.separatorAfter ? metrics.sectionWidth : 0)
            } else {
                width += metrics.sectionWidth
            }
        }
        return { centers, width }
    }
    readonly property real restingLeft: (width - Math.min(restingLayout.width, width - 22)) / 2 - viewport.contentX
    readonly property real rowLeft: viewport.x - viewport.contentX
    readonly property DockTile tooltipTile: !hidden && openPopups === 0
        ? layoutItems.find(item => item instanceof DockTile && item.tooltipAvailable) ?? null : null
    property real pointerX: 0
    property real magnificationStrength: hover.hovered && prefs.magnify && !hidden ? 1 : 0
    Behavior on magnificationStrength { NumberAnimation { duration: 105; easing.type: Easing.OutCubic } }

    function scaleFor(tile: Item): real {
        const center = restingLayout.centers.get(tile)
        if (center === undefined || magnificationStrength === 0) return 1
        const distance = Math.min(1, Math.abs(pointerX - restingLeft - center) / (metrics.magnificationRadius * metrics.pitch))
        return 1 + metrics.magnification * (1 + Math.cos(Math.PI * distance)) / 2 * magnificationStrength
    }

    property int openPopups: 0
    property bool revealed: false
    readonly property bool hidden: !reference && prefs.hideMode !== DockPreferences.AlwaysVisible && !revealed && openPopups === 0
        && (prefs.hideMode === DockPreferences.AutoHide || overlap.item?.count > 0)
    function hold(change) { openPopups = Math.max(0, openPopups + change) }
    function configure() { settings.popup(plate, (plate.width - settings.implicitWidth) / 2, -settings.implicitHeight - 4) }
    function chooseFolder() { foldersDialog.open() }
    function moveTask(from, sceneX) {
        for (let i = 0; i < taskItems.count; i++) {
            const target = taskItems.itemAt(i)
            if (!target) continue
            const left = target.mapToGlobal(0, 0).x
            if (sceneX >= left && sceneX < left + target.width) {
                if (from !== i && taskService.tasks.move(from, i)) taskService.tasks.syncLaunchers()
                return
            }
        }
    }

    anchors { left: true; right: true; bottom: true }
    // Reserve space for the label above the largest zoomed and bouncing icon.
    implicitHeight: Math.max(Math.ceil(metrics.preferredSize * 1.5) + 38,
        Math.ceil(metrics.baseSize * (1 + metrics.magnification) + metrics.artworkBottomInset + metrics.edgeMargin)
        + tooltip.height + tooltip.gap + 12)
    exclusiveZone: reference || prefs.hideMode === DockPreferences.AlwaysVisible ? metrics.shelfHeight + metrics.edgeMargin : 0
    contentItem.palette: Theme.controls
    color: "transparent"
    WlrLayershell.namespace: "new-ui-dock"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    mask: Region { item: hitArea }
    BackgroundEffect.blurRegion: plate.blurRegion

    Loader {
        id: overlap
        active: !panel.reference && panel.prefs.hideMode === DockPreferences.DodgeWindows
        sourceComponent: TaskManager.TasksModel {
            filterByCurrentVirtualDesktop: true
            filterMinimized: true
            filterByRegion: TaskManager.RegionFilterMode.Intersect
            regionGeometry: Qt.rect(panel.screen.x + Math.round((panel.width - plate.width) / 2),
                panel.screen.y + panel.screen.height - panel.metrics.shelfHeight - panel.metrics.edgeMargin,
                plate.width, panel.metrics.shelfHeight)
        }
    }
    Item {
        id: hitArea
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: plate.width
        height: panel.hidden ? 2 : Math.max(panel.metrics.shelfHeight + panel.metrics.edgeMargin, row.height + panel.metrics.edgeMargin)
    }
    HoverHandler {
        id: hover
        parent: panel.contentItem
        blocking: false
        onPointChanged: if (hovered) panel.pointerX = point.position.x
        onHoveredChanged: {
            if (hovered) {
                panel.pointerX = point.position.x
                hideTimer.stop()
                panel.revealed = true
            } else hideTimer.restart()
        }
    }
    Timer { id: hideTimer; interval: 320; onTriggered: panel.revealed = false }
    Item {
        id: shelf
        width: parent.width
        height: parent.height
        y: panel.hidden ? height : 0
        Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        GlassSurface {
            id: plate
            windowOrigin: Qt.point(x, shelf.y + y)
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: panel.metrics.edgeMargin }
            width: Math.min(panel.width - 8, row.width + 8 - 2 * panel.metrics.blend)
            height: panel.metrics.shelfHeight
            TapHandler {
                acceptedButtons: Qt.RightButton
                onTapped: panel.configure()
            }
        }
        Flickable {
            id: viewport
            anchors { horizontalCenter: plate.horizontalCenter; bottom: plate.bottom }
            width: Math.min(row.width, panel.width - 22)
            height: panel.implicitHeight - 8
            contentWidth: row.width
            contentHeight: height
            clip: true
            interactive: contentWidth > width
            boundsBehavior: Flickable.StopAtBounds
            Row {
                id: row
                anchors.bottom: parent.bottom
                height: panel.metrics.artworkBottomInset + Math.ceil(panel.metrics.baseSize * (1 + panel.metrics.magnification * panel.magnificationStrength))
                Repeater {
                    model: panel.reference ? ReferenceDock.applications : []
                    ReferenceTile {
                        required property string modelData
                        dock: panel; title: modelData
                        artworkName: modelData.toLowerCase().replace(/ /g, "-")
                        running: ReferenceDock.running.includes(modelData)
                        menu: settings
                    }
                }
                DockTile {
                    visible: !panel.reference
                    dock: panel; title: I18n.strings.applications
                    icon: "view-app-grid"; menu: settings
                    onActivated: panel.applicationsRequested()
                }
                Repeater {
                    id: taskItems
                    model: panel.reference ? null : panel.taskService.tasks
                    TaskTile { dock: panel }
                }
                ResizeHandle { dock: panel; visible: panel.showRecent }
                Repeater {
                    model: panel.showRecent ? panel.taskService.recentEntries : null
                    RecentTile { dock: panel }
                }
                ResizeHandle { dock: panel }
                Repeater {
                    model: panel.reference ? ["downloads", "trash"] : []
                    ReferenceTile {
                        required property int index
                        required property string modelData
                        dock: panel; artworkName: modelData
                        title: index === 0 ? I18n.strings.downloads : I18n.strings.trash
                        menu: settings
                    }
                }
                Repeater {
                    model: panel.reference ? null : panel.taskService.minimizedTasks
                    MinimizedTile { dock: panel }
                }
                Repeater {
                    model: panel.folders.ordered
                    StackTile {
                        required property FolderContents modelData
                        dock: panel
                        folder: modelData
                    }
                }
            }
        }
    }
    DockTooltip {
        id: tooltip
        title: panel.tooltipTile?.title ?? ""
        iconPosition: {
            const tile = panel.tooltipTile
            if (!tile) return Qt.point(0, 0)
            const anchor = tile.tooltipAnchor
            return Qt.point(panel.rowLeft + tile.x + anchor.x,
                shelf.y + viewport.y + row.y + tile.y + anchor.y)
        }
        visible: panel.tooltipTile !== null && !tooltipDelay.running
    }
    onTooltipTileChanged: {
        if (tooltipTile) tooltipDelay.restart()
        else tooltipDelay.stop()
    }
    Timer {
        id: tooltipDelay
        interval: panel.tooltipTile?.previewAvailable && panel.prefs.windowPreviews ? 300 : 450
    }
    DockHold { dock: panel; active: foldersDialog.visible }
    Dialogs.FolderDialog {
        id: foldersDialog
        title: I18n.strings.addFolderTitle
        acceptLabel: I18n.strings.selectFolder
        rejectLabel: I18n.strings.cancel
        onAccepted: panel.folders.add(selectedFolder)
    }
    DockSettingsMenu { id: settings; dock: panel }
}
