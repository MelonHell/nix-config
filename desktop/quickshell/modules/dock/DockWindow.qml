import QtQuick
import QtQuick.Dialogs as Dialogs
import Quickshell
import Quickshell.Wayland
import org.kde.taskmanager as TaskManager
import qs.design
import qs.services
import qs.i18n
import qs.settings

ShellWindow {
    id: panel
    signal applicationsRequested()

    readonly property bool showRecent: ShellPreferences.showRecent && RecentApps.entries.values.length > 0
    readonly property var layoutItems: {
        const items = Array.from(row.visibleChildren).filter(item => item instanceof DockTile || item instanceof ResizeHandle)
        // A task delegate can be inserted or moved after the folder delegates already exist.
        return items.sort((a, b) => a.Positioner.index - b.Positioner.index)
    }
    readonly property DockMetrics metrics: DockMetrics {
        preferredSize: ShellPreferences.iconSize
        screenWidth: panel.screen?.width ?? panel.width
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
    readonly property real platePadding: 8 - 2 * metrics.blend
    readonly property real restingPlateWidth: Math.max(0, Math.min(metrics.screenWidth - 8, restingLayout.width + platePadding))
    readonly property real shelfDepth: metrics.shelfHeight + metrics.edgeMargin
    readonly property real rowLeft: viewport.x - viewport.contentX
    function tileInView(tile: Item): bool {
        return !hidden && visible && tile.visible
            && tile.x + tile.width > viewport.contentX && tile.x < viewport.contentX + viewport.width
    }
    readonly property DockTile tooltipTile: !hidden && openPopups === 0
        ? layoutItems.find(item => item instanceof DockTile && item.tooltipAvailable) ?? null : null
    property real pointerX: 0
    // Popups anchor to a tile once, so the icons must not shrink while one is open.
    property real magnificationStrength: (hover.hovered || openPopups > 0) && ShellPreferences.magnify && !hidden ? 1 : 0
    Behavior on magnificationStrength { NumberAnimation { duration: Theme.motion.instant; easing.type: Easing.OutCubic } }

    function scaleFor(tile: Item): real {
        const center = restingLayout.centers.get(tile)
        if (center === undefined || magnificationStrength === 0) return 1
        const distance = Math.min(1, Math.abs(pointerX - restingLeft - center) / (metrics.magnificationRadius * metrics.pitch))
        return 1 + metrics.magnification * (1 + Math.cos(Math.PI * distance)) / 2 * magnificationStrength
    }

    property int openPopups: 0
    readonly property bool keyboardHere: contentItem.Window.active
    // The window that was active before the dock took the keyboard. Only a loss that coincides with the dock
    // getting the keyboard is the dock's doing; a click on the desktop or a switch to an empty desktop is not.
    property string activeWindow: ""
    property string lostWindow: ""
    property bool lostToDock: false
    property double lostAt: 0
    property double keyboardAt: 0
    function forgetLostWindow() { lostWindow = ""; lostToDock = false }
    function checkLostToDock() {
        if (!lostWindow || lostToDock || !keyboardHere) return
        if (Math.abs(lostAt - keyboardAt) <= 1000) { lostToDock = true; restoreFocus.restart() }
        else forgetLostWindow()
    }
    property double popupsClosedAt: 0
    onOpenPopupsChanged: {
        if (openPopups === 0) popupsClosedAt = Date.now()
        restoreFocus.restart()
    }
    onKeyboardHereChanged: {
        if (keyboardHere) { keyboardAt = Date.now(); checkLostToDock() }
        restoreFocus.restart()
    }
    Connections {
        target: TaskService.tasks
        function onActiveTaskChanged() {
            const id = TaskService.windowId(TaskService.tasks.activeTask)
            if (id) {
                panel.activeWindow = id
                panel.forgetLostWindow()
            } else if (panel.activeWindow) {
                panel.lostWindow = panel.activeWindow
                panel.lostAt = Date.now()
                panel.activeWindow = ""
                panel.checkLostToDock()
            }
        }
    }
    Timer {
        id: restoreFocus
        interval: Theme.delay.debounce
        onTriggered: {
            if (!panel.lostToDock || panel.openPopups > 0) return
            // After a menu closes the keyboard may come back to the dock late: keep the window for a while.
            if (!panel.keyboardHere && Date.now() - panel.popupsClosedAt < 1000) { restoreFocus.restart(); return }
            const tasks = TaskService.tasks
            const index = TaskService.windowIndex(panel.lostWindow)
            const roles = TaskManager.AbstractTasksModel
            // A window hidden from the menu stays hidden; another desktop or activity is not worth a switch.
            const restorable = panel.keyboardHere && !tasks.activeTask.valid && index.valid
                && !tasks.data(index, roles.IsMinimized) && WindowCommands.isCurrent(index)
            panel.forgetLostWindow()
            if (restorable) tasks.requestActivate(index)
        }
    }
    readonly property bool hidden: autoHide.hidden
    function hold(change) { openPopups = Math.max(0, openPopups + change) }
    function configure() { settings.popup(plate, (plate.width - settings.implicitWidth) / 2, -settings.implicitHeight - 4) }
    function chooseFolder() { foldersDialog.open() }
    function moveTask(from, sceneX) {
        for (let i = 0; i < taskItems.count; i++) {
            const target = taskItems.itemAt(i)
            if (!target) continue
            const left = target.mapToGlobal(0, 0).x
            if (sceneX >= left && sceneX < left + target.width) {
                if (from !== i && TaskService.tasks.move(from, i)) TaskService.tasks.syncLaunchers()
                return
            }
        }
    }

    anchors { left: true; right: true; bottom: true }
    // Reserve space for the label above the largest zoomed and bouncing icon.
    implicitHeight: Math.max(Math.ceil(metrics.preferredSize * 1.5) + 38,
        Math.ceil(metrics.baseSize * (1 + metrics.magnification) + metrics.artworkBottomInset + metrics.edgeMargin)
        + tooltip.height + tooltip.gap + 12)
    exclusiveZone: ShellPreferences.hideMode === ShellPreferences.AlwaysVisible ? shelfDepth : 0
    namespace: "sequoia-dock"
    // KWin refuses the popup grab of a menu unless this surface can take the keyboard (None and a switch to OnDemand on open both lose the menu).
    // A click therefore deactivates the focused window; restoreFocus gives it back after the popups close.
    keyboardFocus: WlrKeyboardFocus.OnDemand
    mask: Region { item: hitArea }
    BackgroundEffect.blurRegion: plate.blurRegion

    EdgeAutoHide {
        id: autoHide
        dodgeWindows: ShellPreferences.hideMode === ShellPreferences.DodgeWindows
        alwaysHide: ShellPreferences.hideMode === ShellPreferences.AutoHide
        // Wayland sends no pointer motion during a drag, so a dragged file is what reveals a hidden dock.
        hovered: hover.hovered || fileDrag.containsDrag
        held: panel.openPopups > 0
        // Use the resting width so magnification cannot change what counts as overlap.
        screenRegion: {
            const screen = panel.screen
            if (!screen) return Qt.rect(0, 0, 0, 0)
            const inset = (screen.width - panel.restingPlateWidth) / 2
            const bottom = screen.y + screen.height
            return Qt.rect(screen.x + Math.floor(inset), bottom - Math.ceil(panel.shelfDepth),
                screen.width - 2 * Math.floor(inset), Math.ceil(panel.shelfDepth))
        }
    }
    Item {
        id: hitArea
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: panel.hidden ? panel.restingPlateWidth : plate.width
        height: panel.hidden ? autoHide.revealThickness : Math.max(panel.shelfDepth, row.height + panel.metrics.edgeMargin)
        DropArea {
            id: fileDrag
            anchors.fill: parent
            onEntered: event => { event.accepted = event.hasUrls }
            // Nothing happens on the bare plate, so the source must not be told the file was taken.
            onDropped: event => { event.accepted = false }
        }
    }
    HoverHandler {
        id: hover
        parent: panel.contentItem
        blocking: false
        onPointChanged: if (hovered) panel.pointerX = point.position.x
        onHoveredChanged: if (hovered) panel.pointerX = point.position.x
    }
    Item {
        id: shelf
        width: parent.width
        height: parent.height
        y: panel.hidden ? height : 0
        Behavior on y { NumberAnimation { duration: autoHide.transitionDuration; easing.type: Easing.OutCubic } }

        GlassSurface {
            id: plate
            windowOrigin: Qt.point(x, shelf.y + y)
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: panel.metrics.edgeMargin }
            width: Math.max(0, Math.min(panel.width - 8, row.width + panel.platePadding))
            height: panel.metrics.shelfHeight
            TapHandler {
                acceptedButtons: Qt.RightButton
                onTapped: panel.configure()
            }
        }
        Flickable {
            id: viewport
            anchors { horizontalCenter: plate.horizontalCenter; bottom: plate.bottom }
            width: Math.max(0, Math.min(row.width, panel.width - 22))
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
                DockTile {
                    dock: panel; title: I18n.strings.applications
                    icon: "view-app-grid"; menu: settings
                    onActivated: { panel.forgetLostWindow(); panel.applicationsRequested() }
                }
                Repeater {
                    id: taskItems
                    model: TaskService.tasks
                    TaskTile { dock: panel }
                }
                ResizeHandle { dock: panel; visible: panel.showRecent }
                Repeater {
                    model: panel.showRecent ? RecentApps.entries : null
                    RecentTile { dock: panel }
                }
                ResizeHandle { dock: panel }
                Repeater {
                    model: TaskService.minimizedTasks
                    MinimizedTile { dock: panel }
                }
                Repeater {
                    model: DockFolders.ordered
                    StackTile {
                        required property FolderContents modelData
                        dock: panel
                        folder: modelData
                    }
                }
            }
        }
    }
    Tooltip {
        id: tooltip
        readonly property int gap: 14
        wrapTitle: false
        maximumWidth: panel.width
        subject: panel.tooltipTile
        delay: panel.tooltipTile?.previewAvailable && ShellPreferences.windowPreviews
            ? Theme.delay.dockTooltipPreview : Theme.delay.dockTooltip
        title: panel.tooltipTile?.title ?? ""
        readonly property point iconPosition: {
            const tile = panel.tooltipTile
            if (!tile) return Qt.point(0, 0)
            const anchor = tile.tooltipAnchor
            return Qt.point(panel.rowLeft + tile.x + anchor.x,
                shelf.y + viewport.y + row.y + tile.y + anchor.y)
        }
        anchorX: iconPosition.x
        y: Math.round(iconPosition.y - height - gap)
    }
    DockHold { dock: panel; active: foldersDialog.visible }
    Dialogs.FolderDialog {
        id: foldersDialog
        title: I18n.strings.addFolderTitle
        acceptLabel: I18n.strings.selectFolder
        rejectLabel: I18n.strings.cancel
        onAccepted: DockFolders.add(selectedFolder)
    }
    DockSettingsMenu { id: settings; dock: panel }
}
