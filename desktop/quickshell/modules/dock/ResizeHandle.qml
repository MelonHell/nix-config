import QtQuick
import qs.services

Item {
    id: handle
    required property var dock
    anchors.bottom: parent.bottom
    width: handle.dock.metrics.sectionWidth; height: handle.dock.metrics.shelfHeight
    DockSeparator {
        anchors.horizontalCenter: parent.horizontalCenter
        y: topInset
        shelfHeight: handle.dock.metrics.shelfHeight
    }
    DockHold { dock: handle.dock; active: drag.pressed }
    MouseArea {
        id: drag
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        cursorShape: Qt.SizeVerCursor
        preventStealing: true
        property real pressY
        property int startSize
        onPressed: mouse => {
            pressY = mapToGlobal(mouse.x, mouse.y).y
            startSize = DockPreferences.iconSize
        }
        onPositionChanged: mouse => {
            if (!pressed) return
            const delta = pressY - mapToGlobal(mouse.x, mouse.y).y
            DockPreferences.iconSize = handle.dock.metrics.clampPreference(startSize + Math.round(delta))
        }
    }
    TapHandler { acceptedButtons: Qt.RightButton; onTapped: handle.dock.configure() }
}
