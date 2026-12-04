import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Effects
import org.kde.kirigami as Kirigami

Item {
    id: tile
    required property var dock
    required property int slot
    required property string title
    required property var icon
    property bool running: false
    property bool urgent: false
    property int badge: 0
    property real progress: -1
    property Component artwork
    property bool separatorAfter: false
    property bool previewAvailable: false
    property bool reorderable: false
    property var menu
    property var preview
    signal activated(int button, int modifiers)
    signal scrolled(int direction)
    signal reordered(real sceneX)
    signal filesDropped(var urls)

    readonly property real distance: Math.min(1, Math.abs(dock.hoverSlot - slot) / 2.2)
    property real zoom: dock.prefs.magnify && dock.hoverSlot > -5
        ? (1 + Math.cos(Math.PI * distance)) * 0.20 : 0
    Behavior on zoom { NumberAnimation { duration: 105; easing.type: Easing.OutCubic } }
    readonly property int iconHeight: Math.round(dock.baseSize * (1 + zoom))
    width: iconHeight + dock.spacing + (separatorAfter ? dock.sectionWidth : 0)
    height: iconHeight + dock.artworkBottomInset
    anchors.bottom: parent.bottom
    Accessible.role: Accessible.Button
    Accessible.name: title
    Accessible.onPressAction: activated(Qt.LeftButton, Qt.NoModifier)
    activeFocusOnTab: true
    Keys.onReturnPressed: activated(Qt.LeftButton, Qt.NoModifier)
    Keys.onSpacePressed: activated(Qt.LeftButton, Qt.NoModifier)
    Keys.onMenuPressed: showMenu()

    function showMenu() {
        delay.stop()
        if (preview) preview.close()
        if (menu) menu.popup(tile, Math.round((width - menu.implicitWidth) / 2), -menu.implicitHeight - 5)
    }

    Kirigami.Icon {
        id: glyph
        x: dock.spacing / 2
        y: -bounceOffset
        width: tile.iconHeight
        height: width
        source: tile.artwork ? "" : tile.icon
        Loader { anchors.fill: parent; sourceComponent: tile.artwork }
        animated: false
        property real bounceOffset: 0
        SequentialAnimation on bounceOffset {
            id: bounce
            running: tile.urgent
            loops: tile.urgent ? 3 : 1
            NumberAnimation { to: 12; duration: 150; easing.type: Easing.OutQuad }
            NumberAnimation { to: 0; duration: 220; easing.type: Easing.OutBounce }
        }
        RectangularShadow {
            anchors.fill: badgeBubble
            visible: badgeBubble.visible
            radius: badgeBubble.radius
            color: Qt.rgba(0, 0, 0, 0.25)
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
            color: "#ff3b30"
            Text { id: label; anchors.centerIn: parent; color: "white"; font.pixelSize: 10; font.weight: Font.Medium; text: tile.badge }
        }
    }
    Rectangle {
        anchors { horizontalCenter: glyph.horizontalCenter; bottom: glyph.bottom; bottomMargin: 2 }
        width: glyph.width * 0.7; height: 5; radius: 2
        visible: tile.progress >= 0
        color: "#ac262629"
        Rectangle { width: parent.width * Math.min(1, tile.progress); height: parent.height; radius: 2; color: "#62adee" }
    }
    DockSeparator {
        visible: tile.separatorAfter
        shelfHeight: dock.shelfHeight
        anchors { right: parent.right; rightMargin: (dock.sectionWidth - width) / 2 }
        y: tile.height - dock.shelfHeight + dock.shelfHeight * 9 / 64
    }
    function launchAnimation() { bounce.restart() }

    Rectangle {
        anchors.horizontalCenter: glyph.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: dock.indicatorBottomInset
        width: 4; height: 4; radius: 2
        visible: tile.running
        color: Qt.rgba(1, 1, 1, 0.55)
    }
    Rectangle {
        anchors.fill: parent
        radius: 8
        color: "transparent"
        border.width: parent.activeFocus ? 2 : 0
        border.color: Kirigami.Theme.highlightColor
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        preventStealing: true
        property real startX: 0
        property bool dragging: false
        onEntered: {
            dock.hoverSlot = tile.slot
            if (tile.previewAvailable && dock.prefs.windowPreviews) delay.restart()
        }
        onExited: {
            delay.stop()
            if (Math.abs(dock.hoverSlot - tile.slot) <= 0.5) dock.hoverSlot = -10
        }
        onPressed: event => {
            delay.stop()
            startX = mapToGlobal(event.x, event.y).x
            dragging = false
        }
        onPositionChanged: event => {
            if (containsMouse && !pressed)
                dock.hoverSlot = tile.slot + Math.max(-0.48, Math.min(0.48, event.x / width - 0.5))
            if (tile.reorderable && (pressedButtons & Qt.LeftButton)
                && Math.abs(mapToGlobal(event.x, event.y).x - startX) >= Qt.styleHints.startDragDistance)
                dragging = true
        }
        onReleased: event => {
            if (event.button === Qt.RightButton) tile.showMenu()
            else if (dragging) tile.reordered(mapToGlobal(event.x, event.y).x)
            else if (containsMouse) tile.activated(event.button, event.modifiers)
        }
        onWheel: event => { tile.scrolled(event.angleDelta.y >= 0 ? -1 : 1); event.accepted = true }
        Controls.ToolTip.visible: containsMouse && !pressed && !(tile.menu?.visible ?? false)
            && !(tile.preview?.visible ?? false) && !(tile.previewAvailable && dock.prefs.windowPreviews)
        Controls.ToolTip.delay: 450
        Controls.ToolTip.text: tile.title
    }
    DropArea {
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
        interval: 650
        onTriggered: {
            if (mouse.containsMouse && tile.preview && !(tile.menu?.visible ?? false))
                tile.preview.open()
        }
    }
}
