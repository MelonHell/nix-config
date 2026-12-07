import QtQuick
import qs.design
import QtQuick.Effects
import Quickshell
import org.kde.kirigami as Kirigami
import qs.services
import qs.settings

Item {
    id: tile
    required property var dock
    required property string title
    required property var icon
    property bool running: false
    property bool urgent: false
    // The application was launched and its window has not appeared yet.
    property bool launching: false
    property int badge: 0
    property real progress: -1
    property Component artwork
    property bool separatorAfter: false
    property bool previewAvailable: false
    property bool cyclesOnWheel: false
    property bool acceptsFileDrops: false
    property bool reorderable: false
    property DockMenu menu
    property DockPopup preview
    // Heavy menus and previews are built on first use.
    property LazyLoader lazyMenu
    property LazyLoader lazyPreview
    signal activated(int button, int modifiers)
    signal scrolled(int direction)
    signal reordered(real sceneX)
    signal filesDropped(var urls)

    readonly property bool hovered: mouse.containsMouse
    readonly property bool tooltipAvailable: visible && hovered && !mouse.pressed && title.trim().length > 0
        && mouse.mouseX < iconHeight + dock.metrics.spacing && !(menu?.visible ?? false) && !(preview?.visible ?? false)
    readonly property point tooltipAnchor: Qt.point(glyph.x + glyph.width / 2, glyph.y)
    readonly property int iconHeight: Math.round(dock.metrics.baseSize * dock.scaleFor(tile))
    width: iconHeight + dock.metrics.spacing + (separatorAfter ? dock.metrics.sectionWidth : 0)
    height: iconHeight + dock.metrics.artworkBottomInset
    anchors.bottom: parent.bottom
    Accessible.role: Accessible.Button
    Accessible.name: title
    Accessible.onPressAction: activated(Qt.LeftButton, Qt.NoModifier)
    activeFocusOnTab: true
    Keys.onReturnPressed: activated(Qt.LeftButton, Qt.NoModifier)
    Keys.onEnterPressed: activated(Qt.LeftButton, Qt.NoModifier)
    Keys.onSpacePressed: activated(Qt.LeftButton, Qt.NoModifier)
    Keys.onMenuPressed: event => showMenu(event.modifiers)

    function ensureMenu() {
        if (!menu && lazyMenu) {
            lazyMenu.active = true
            menu = lazyMenu.item
        }
    }
    function ensurePreview() {
        if (!preview && lazyPreview) {
            lazyPreview.active = true
            preview = lazyPreview.item
        }
    }

    function showMenu(modifiers) {
        delay.stop()
        if (preview) preview.close()
        ensureMenu()
        if (menu) menu.popupForTile(tile, modifiers)
    }

    Kirigami.Icon {
        id: glyph
        x: dock.metrics.spacing / 2
        y: -bounceOffset
        width: tile.iconHeight
        height: width
        source: tile.artwork ? "" : tile.icon
        roundToIconSize: false
        Loader { anchors.fill: parent; sourceComponent: tile.artwork }
        animated: false
        property real bounceOffset: 0
        SequentialAnimation on bounceOffset {
            id: bounce
            running: tile.urgent || tile.launching
            alwaysRunToEnd: true
            loops: tile.launching ? Animation.Infinite : (tile.urgent ? 3 : 1)
            NumberAnimation { to: 12; duration: Theme.motion.standard; easing.type: Easing.OutQuad }
            NumberAnimation { to: 0; duration: Theme.motion.slow; easing.type: Easing.OutBounce }
        }
        RectangularShadow {
            anchors.fill: badgeBubble
            visible: badgeBubble.visible
            radius: badgeBubble.radius
            color: Theme.materials.dock.badgeShadow
            offset.y: 1
            blur: 1.5
        }
        Rectangle {
            id: badgeBubble
            visible: tile.badge > 0
            anchors { right: parent.right; top: parent.top; topMargin: 1.5 }
            radius: height / 2
            width: Math.max(height, label.implicitWidth + 8)
            height: 18
            color: Theme.palette.system.red
            Text { id: label; anchors.centerIn: parent; color: Theme.palette.selection.foreground; font.pixelSize: Theme.type.badge; font.weight: Theme.type.weight.medium; text: tile.badge }
        }
    }
    Rectangle {
        anchors { horizontalCenter: glyph.horizontalCenter; bottom: glyph.bottom; bottomMargin: 2 }
        width: glyph.width * 0.7; height: 5; radius: Theme.radius.tiny
        visible: tile.progress >= 0
        color: Theme.palette.control.track
        Rectangle { width: parent.width * Math.min(1, tile.progress); height: parent.height; radius: Theme.radius.tiny; color: Theme.palette.control.accent }
    }
    DockSeparator {
        visible: tile.separatorAfter
        shelfHeight: dock.metrics.shelfHeight
        anchors { right: parent.right; rightMargin: (dock.metrics.sectionWidth - width) / 2 }
        y: tile.height - shelfHeight + topInset
    }
    function launchAnimation() { bounce.restart() }

    Rectangle {
        anchors.horizontalCenter: glyph.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: dock.metrics.indicatorBottomInset
        width: 4; height: 4; radius: Theme.radius.tiny
        visible: tile.running
        color: Theme.materials.dock.runningIndicator
    }
    Rectangle {
        anchors.fill: parent
        radius: Theme.radius.field
        color: "transparent"
        border.width: parent.activeFocus ? 2 : 0
        border.color: tile.palette.highlight
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        preventStealing: true
        property real startX: 0
        property bool dragging: false
        property real wheelDelta: 0
        onEntered: {
            if (tile.previewAvailable && ShellPreferences.windowPreviews) delay.restart()
        }
        onExited: delay.stop()
        onPressed: event => {
            delay.stop()
            startX = mapToGlobal(event.x, event.y).x
            dragging = false
        }
        onPositionChanged: event => {
            if (tile.reorderable && (pressedButtons & Qt.LeftButton)
                && Math.abs(mapToGlobal(event.x, event.y).x - startX) >= Qt.styleHints.startDragDistance)
                dragging = true
        }
        onReleased: event => {
            if (event.button === Qt.RightButton) tile.showMenu(event.modifiers)
            else if (dragging) tile.reordered(mapToGlobal(event.x, event.y).x)
            else if (containsMouse) tile.activated(event.button, event.modifiers)
        }
        onWheel: event => {
            // A touchpad sends many small deltas, a wheel notch is 120: they add up, and a leftover of one gesture must not join the next.
            const delta = event.pixelDelta.x || event.pixelDelta.y ? event.pixelDelta : event.angleDelta
            event.accepted = tile.cyclesOnWheel && Math.abs(delta.y) > Math.abs(delta.x)
            if (!event.accepted) return
            wheelIdle.restart()
            wheelDelta += event.angleDelta.y
            const notches = Math.trunc(wheelDelta / 120)
            for (let i = 0; i < Math.abs(notches); i++)
                tile.scrolled(notches > 0 ? -1 : 1)
            wheelDelta -= notches * 120
        }
    }
    Timer { id: wheelIdle; interval: Theme.delay.wheelIdle; onTriggered: mouse.wheelDelta = 0 }
    // A tile's DropArea takes the drag from the dock's own, so the tile must keep the dock revealed itself.
    DockHold { dock: tile.dock; active: fileDrop.containsDrag }
    DropArea {
        id: fileDrop
        enabled: tile.acceptsFileDrops
        anchors.fill: parent
        onEntered: event => { event.accepted = event.hasUrls }
        onDropped: event => {
            if (event.hasUrls) {
                tile.filesDropped(event.urls)
                event.acceptProposedAction()
            }
        }
    }
    Timer {
        id: delay
        interval: Theme.delay.dockPreview
        onTriggered: {
            if (mouse.containsMouse && !(tile.menu?.visible ?? false)) {
                tile.ensurePreview()
                tile.preview?.open()
            }
        }
    }
}
