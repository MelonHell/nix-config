import QtQuick
import QtQuick.Controls.Basic as Controls
import Quickshell
import Quickshell.Wayland
import qs.design
import qs.i18n
import qs.services

PanelWindow {
    id: spotlight
    required property TaskService taskService
    property ShellScreen targetScreen
    property string mode: "search"
    readonly property bool applicationsOnly: mode === "apps"
    readonly property bool searching: search.text.trim().length > 0
    readonly property bool browsing: applicationsOnly && !searching
    property point lastPointer
    property bool pointerSeen: false
    // The sheet resizes with the results, but not on the reset that happens as it opens.
    property bool animateSheet: false
    readonly property int resizeDuration: 120

    visible: false
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "new-ui-spotlight"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    contentItem.palette: Theme.controls
    color: "transparent"
    BackgroundEffect.blurRegion: sheet.blurRegion

    function openOn(target: ShellScreen, requestedMode: string) {
        if (!taskService.connectedScreens.includes(target)) return
        if (visible && targetScreen !== target) close()
        targetScreen = target
        screen = target
        mode = requestedMode
        if (visible) reset()
        else visible = true
    }

    function close() {
        pinMenu.close()
        visible = false
        targetScreen = null
    }

    function reset() {
        pointerSeen = false
        pinMenu.close()
        search.clear()
        resetResults()
        search.forceActiveFocus()
    }

    function showMode(nextMode: string) {
        mode = nextMode
        resetResults()
        search.forceActiveFocus()
    }

    // Enter works at once in both modes: the first entry is selected.
    function resetResults() {
        apps.currentIndex = apps.count > 0 ? 0 : -1
        apps.positionViewAtBeginning()
        results.currentIndex = results.count > 0 ? 0 : -1
        results.positionViewAtBeginning()
    }

    function pageStep(): int {
        return browsing ? sheet.appColumns * Math.max(1, Math.floor(apps.height / sheet.appCellHeight))
            : Math.max(1, Math.floor(results.height / sheet.resultRowHeight))
    }

    function selectByPointer(view: Item, index: int, scenePosition: point) {
        const moved = scenePosition.x !== lastPointer.x || scenePosition.y !== lastPointer.y
        lastPointer = scenePosition
        // The first position is only the pointer resting where the window appeared.
        if (moved && pointerSeen) view.currentIndex = index
        pointerSeen = true
    }

    function selectEdge(last: bool) {
        const view = browsing ? apps : results
        if (!view.count) return
        view.currentIndex = last ? view.count - 1 : 0
        view.positionViewAtIndex(view.currentIndex, browsing ? GridView.Contain : ListView.Contain)
    }

    function moveSelection(step: int) {
        const view = browsing ? apps : results
        if (!view.count) return
        const index = view.currentIndex < 0 ? 0 : view.currentIndex + step
        view.currentIndex = Math.max(0, Math.min(view.count - 1, index))
        view.positionViewAtIndex(view.currentIndex, browsing ? GridView.Contain : ListView.Contain)
    }

    function activate(entry: var) {
        if (!entry) return
        const entries = browsing ? finder.applications : finder.results
        const current = entries.find(result => result.id === entry.id)
        if (current && finder.activate(current)) close()
    }

    function showPinMenu(entry: var, position: point) {
        if (!entry?.desktopId) return
        pinMenu.desktopId = entry.desktopId
        pinMenu.popup(sheet, position.x, position.y)
    }

    onVisibleChanged: {
        animateSheet = false
        if (!visible) return
        reset()
        Qt.callLater(() => spotlight.animateSheet = spotlight.visible)
    }

    Connections {
        target: spotlight.taskService
        function onConnectedScreensChanged() {
            if (spotlight.visible && !spotlight.taskService.connectedScreens.includes(spotlight.targetScreen))
                spotlight.close()
        }
    }

    SpotlightSearch {
        id: finder
        taskService: spotlight.taskService
        query: search.text
        active: spotlight.visible
        applicationsOnly: spotlight.applicationsOnly
    }


    MouseArea {
        anchors.fill: parent
        onClicked: spotlight.close()
    }

    GlassSurface {
        id: sheet
        // Escape from any focused entry, for example after the pin menu closed on a tile.
        Keys.onEscapePressed: event => {
            event.accepted = !pinMenu.visible && !search.inputMethodComposing
            if (event.accepted) spotlight.close()
        }
        windowOrigin: Qt.point(x, y)
        readonly property int inset: 14
        readonly property int appColumns: Math.max(1, Math.floor((width - 2 * inset) / 92))
        readonly property int appCellHeight: 82
        readonly property int resultRowHeight: 47
        readonly property int headerHeight: modes.y + modes.height + 8
        readonly property int maxBodyHeight: 4 * appCellHeight
        readonly property int emptyBodyHeight: 88
        // Size the sheet from the data before either view lays out its delegates.
        readonly property int bodyHeight: {
            if (spotlight.browsing) {
                const rows = Math.ceil(finder.applications.length / appColumns)
                return Math.max(emptyBodyHeight, Math.min(maxBodyHeight, rows * appCellHeight))
            }
            if (!spotlight.searching) return 0
            const count = finder.results.length
            return count ? Math.min(maxBodyHeight, count * resultRowHeight) : emptyBodyHeight
        }
        width: Math.min(624, Math.max(1, spotlight.width - 32))
        height: Math.min(Math.max(1, spotlight.height - y - 16), headerHeight + bodyHeight + (bodyHeight > 0 ? 10 : 0))
        y: Math.max(16, Math.round((spotlight.height - headerHeight - maxBodyHeight - 10) / 2))
        anchors.horizontalCenter: parent.horizontalCenter
        Behavior on height {
            enabled: spotlight.animateSheet
            NumberAnimation { duration: spotlight.resizeDuration; easing.type: Easing.OutCubic }
        }
        MouseArea { anchors.fill: parent }

        Controls.TextField {
            id: search
            objectName: "spotlightSearch"
            anchors {
                left: parent.left; right: parent.right; top: parent.top
                leftMargin: sheet.inset; rightMargin: sheet.inset
            }
            height: 54
            leftPadding: 31
            verticalAlignment: TextInput.AlignVCenter
            background: null
            selectByMouse: true
            placeholderText: spotlight.applicationsOnly ? I18n.strings.searchApplications : I18n.strings.spotlightPlaceholder
            placeholderTextColor: Theme.palette.text.placeholder
            font.family: Theme.textFont
            font.pixelSize: 24
            Accessible.name: placeholderText
            onTextChanged: Qt.callLater(spotlight.resetResults)
            onAccepted: spotlight.activate((spotlight.browsing ? apps : results).currentItem?.modelData)
            // Keys instead of a Shortcut: an input method that is composing keeps its Escape.
            Keys.onEscapePressed: event => {
                event.accepted = !inputMethodComposing && !pinMenu.visible
                if (event.accepted) spotlight.close()
            }

            Keys.onPressed: event => {
                if (inputMethodComposing) return
                switch (event.key) {
                case Qt.Key_Up:
                    spotlight.moveSelection(spotlight.browsing ? -sheet.appColumns : -1)
                    break
                case Qt.Key_Down:
                    spotlight.moveSelection(spotlight.browsing ? sheet.appColumns : 1)
                    break
                case Qt.Key_PageUp:
                case Qt.Key_PageDown:
                    spotlight.moveSelection(event.key === Qt.Key_PageUp ? -spotlight.pageStep() : spotlight.pageStep())
                    break
                case Qt.Key_Home:
                case Qt.Key_End:
                    if (text.length > 0) return
                    spotlight.selectEdge(event.key === Qt.Key_End)
                    break
                case Qt.Key_Left:
                case Qt.Key_Right:
                    if (!spotlight.browsing || text.length > 0) return
                    spotlight.moveSelection(event.key === Qt.Key_Left ? -1 : 1)
                    break
                case Qt.Key_Menu:
                case Qt.Key_F10: {
                    if (event.key === Qt.Key_F10 && !(event.modifiers & Qt.ShiftModifier)) return
                    const current = (spotlight.browsing ? apps : results).currentItem
                    if (current) spotlight.showPinMenu(current.modelData, current.mapToItem(sheet, current.width / 2, current.height / 2))
                    break
                }
                default:
                    return
                }
                event.accepted = true
            }

            StatusSymbol {
                symbol: "search"
                x: 4
                scale: 1.25
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        Rectangle {
            id: divider
            anchors { left: parent.left; right: parent.right; top: search.bottom }
            height: 1
            color: Theme.palette.state.separator
        }

        Row {
            id: modes
            anchors { left: search.left; top: divider.bottom; topMargin: 6 }
            spacing: 4
            Controls.ButtonGroup { id: modeGroup }

            Repeater {
                model: [
                    { mode: "search", text: I18n.strings.search },
                    { mode: "apps", text: I18n.strings.applications }
                ]
                delegate: Controls.Button {
                    id: modeButton
                    required property var modelData
                    objectName: "spotlightMode-" + modelData.mode
                    text: modelData.text
                    checkable: true
                    checked: spotlight.mode === modelData.mode
                    Controls.ButtonGroup.group: modeGroup
                    focusPolicy: Qt.TabFocus
                    onClicked: spotlight.showMode(modelData.mode)
                    Keys.onEscapePressed: if (!pinMenu.visible) spotlight.close()
                    leftPadding: 11
                    rightPadding: 11
                    height: 24
                    font.family: Theme.textFont
                    font.pixelSize: Theme.metrics.type.supporting
                    font.weight: Font.Medium
                    background: ControlBackground {
                        radius: 7
                        color: modeButton.checked ? Theme.palette.selection.inactiveBackground : "transparent"
                        pressed: modeButton.down
                        hovered: modeButton.hovered
                        focused: modeButton.visualFocus
                    }
                }
            }
        }

        GridView {
            id: apps
            objectName: "spotlightApps"
            readonly property SpotlightEntry tooltipEntry: {
                if (!spotlight.visible || !visible || moving || pinMenu.visible || !appHover.hovered)
                    return null
                // GridView places its hover handler on the scrolling content item.
                const position = appHover.point.position
                if (position.y < contentY || position.y >= contentY + height)
                    return null
                const tile = itemAt(position.x, position.y)
                return tile?.titleTruncated ? tile : null
            }
            anchors { left: search.left; right: search.right; top: parent.top; bottom: parent.bottom; topMargin: sheet.headerHeight; bottomMargin: 10 }
            visible: spotlight.browsing
            clip: true
            cellWidth: Math.floor(width / sheet.appColumns)
            cellHeight: sheet.appCellHeight
            boundsBehavior: Flickable.StopAtBounds
            keyNavigationEnabled: false
            currentIndex: -1
            model: ScriptModel {
                objectProp: "id"
                values: spotlight.visible && spotlight.browsing ? finder.applications : []
            }
            onCountChanged: if (count > 0 && currentIndex < 0) currentIndex = 0
            onTooltipEntryChanged: {
                if (tooltipEntry) tooltipDelay.restart()
                else tooltipDelay.stop()
            }
            HoverHandler { id: appHover }
            Controls.ScrollBar.vertical: Controls.ScrollBar { width: 5 }
            delegate: SpotlightEntry {
                id: tile
                width: apps.cellWidth - 4
                height: apps.cellHeight - 4
                asTile: true
                selected: GridView.isCurrentItem
                onPointerMoved: scenePosition => spotlight.selectByPointer(apps, index, scenePosition)
                onClicked: spotlight.activate(modelData)
                onPinRequested: point => spotlight.showPinMenu(modelData, tile.mapToItem(sheet, point))
            }
        }

        ListView {
            id: results
            objectName: "spotlightResults"
            anchors.fill: apps
            visible: spotlight.searching
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            keyNavigationEnabled: false
            model: ScriptModel {
                objectProp: "id"
                values: spotlight.visible && spotlight.searching ? finder.results : []
            }
            onCountChanged: if (count > 0 && currentIndex < 0) currentIndex = 0
            Controls.ScrollBar.vertical: Controls.ScrollBar { width: 5 }
            delegate: SpotlightEntry {
                id: result
                width: results.width - 7
                height: sheet.resultRowHeight
                selected: ListView.isCurrentItem
                onPointerMoved: scenePosition => spotlight.selectByPointer(results, index, scenePosition)
                onClicked: spotlight.activate(modelData)
                onPinRequested: point => spotlight.showPinMenu(modelData, result.mapToItem(sheet, point))
            }
        }

        Text {
            anchors.centerIn: apps
            visible: (spotlight.browsing && apps.count === 0) || (spotlight.searching && results.count === 0)
            text: spotlight.browsing ? I18n.strings.spotlightNoApplications
                : finder.searching ? I18n.strings.spotlightSearching
                : !finder.fileIndexingDisabled || spotlight.applicationsOnly ? I18n.strings.noResults
                : I18n.strings.spotlightFilesUnavailable
            color: Theme.palette.text.secondaryLabel
            font.family: Theme.textFont
            font.pixelSize: Theme.metrics.type.body
        }

        ShellMenu {
            id: pinMenu
            property string desktopId
            readonly property string pinnedUrl: spotlight.taskService?.launcherFor(desktopId) || ""
            popupType: Controls.Popup.Item
            background: PopupSurface {
                color: Qt.alpha(Theme.palette.surface.menu, Theme.materials.unblurredPopupOpacity)
            }
            onClosed: if (spotlight.visible) search.forceActiveFocus()
            ShellMenuItem {
                text: pinMenu.pinnedUrl !== "" ? I18n.strings.unpin : I18n.strings.pin
                onTriggered: {
                    if (pinMenu.pinnedUrl !== "")
                        spotlight.taskService.tasks.requestRemoveLauncher(pinMenu.pinnedUrl)
                    else
                        spotlight.taskService.pin(pinMenu.desktopId)
                }
            }
        }
    }

    Timer {
        id: tooltipDelay
        interval: 700
    }

    TooltipBubble {
        readonly property SpotlightEntry tile: apps.tooltipEntry
        readonly property real gridTop: sheet.y + apps.y
        readonly property real visibleTop: Math.max(gridTop, gridTop + (tile?.y ?? 0) - apps.contentY)
        readonly property real visibleBottom: Math.min(gridTop + apps.height, gridTop + (tile ? tile.y + tile.height : 0) - apps.contentY)
        readonly property int gap: 3

        visible: !!tile && !tooltipDelay.running
        title: tile?.text ?? ""
        anchorX: sheet.x + apps.x + (tile ? tile.x + tile.width / 2 : 0) - apps.contentX
        arrowUp: visibleTop < height + gap
        y: Math.round(Math.max(0, Math.min(spotlight.height - height,
            arrowUp ? visibleBottom + gap : visibleTop - height - gap)))
    }
}
