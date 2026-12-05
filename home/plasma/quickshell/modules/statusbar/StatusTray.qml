import QtQuick
import QtQuick.Controls.Basic as Controls
import Quickshell
import Quickshell.Services.SystemTray
import qs.i18n

Row {
    id: tray
    required property real availableWidth
    required property real screenHeight
    required property Item popupAnchor
    property alias overflowButton: overflowButton
    property SystemTrayItem overflowMenuItem
    property bool openingOverflowMenu: false
    readonly property bool overflowVisible: overflow.visible
    readonly property bool menuVisible: overflowButton.selected
        || Array.from(children).some(child => child instanceof TrayItemButton && child.selected)
    readonly property int cellWidth: overflowButton.implicitWidth
    readonly property var items: Array.from(SystemTray.items.values)
    readonly property var activeItems: items.filter(item => item.status !== Status.Passive)
    readonly property int columns: Math.max(0, Math.floor(availableWidth / cellWidth))
    readonly property int inlineCount: activeItems.length === items.length && items.length <= columns
        ? items.length : Math.min(activeItems.length, Math.max(0, columns - 1))

    Repeater {
        model: ScriptModel { values: tray.activeItems.slice(0, tray.inlineCount) }
        TrayItemButton {
            id: inlineButton
            width: tray.cellWidth
            contextMenu: ExportedMenu { trayHandle: inlineButton.modelData?.menu ?? null }
        }
    }

    StatusButton {
        id: overflowButton
        visible: hiddenItems.values.length > 0
        symbol: "trayOverflow"
        text: I18n.strings.trayOverflow
        selected: overflow.visible || tray.openingOverflowMenu || overflowMenu.visible
        onClicked: {
            if (overflowMenu.visible) overflowMenu.close()
            else if (overflow.visible) overflow.close()
            else if (!tray.openingOverflowMenu) overflow.open()
        }
        onVisibleChanged: {
            if (!visible) {
                overflow.close()
                overflowMenu.close()
            }
        }
        ExportedMenu {
            id: overflowMenu
            trayHandle: tray.overflowMenuItem?.hasMenu ? tray.overflowMenuItem.menu : null
            onTrayHandleChanged: if (!trayHandle && visible) close()
            onClosed: Qt.callLater(() => {
                if (!visible && !tray.openingOverflowMenu) tray.overflowMenuItem = null
            })
        }
    }

    ScriptModel {
        id: hiddenItems
        values: {
            const inline = tray.activeItems.slice(0, tray.inlineCount)
            return tray.items.filter(item => !inline.includes(item))
        }
    }

    StatusPopover {
        id: overflow
        parent: tray.popupAnchor
        closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutsideParent
        onOpened: grid.currentItem?.forceActiveFocus()
        onClosed: {
            grid.currentIndex = 0
            if (tray.openingOverflowMenu) Qt.callLater(() => {
                // Open from the panel after the grid's popup window releases its grab.
                if (overflowButton.visible && overflowMenu.trayHandle)
                    overflowMenu.popupBelow(overflowButton, 0)
                else tray.overflowMenuItem = null
                tray.openingOverflowMenu = false
            })
        }

        contentItem: GridView {
            id: grid
            readonly property int columnCount: Math.max(1, Math.min(6, hiddenItems.values.length))
            implicitWidth: columnCount * cellWidth
            implicitHeight: Math.min(Math.ceil(count / columnCount) * cellHeight,
                Math.max(cellHeight, Math.floor((tray.screenHeight - 90) / cellHeight) * cellHeight))
            cellWidth: tray.cellWidth
            cellHeight: overflowButton.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            keyNavigationEnabled: true
            model: hiddenItems
            onCurrentItemChanged: if (overflow.opened) currentItem?.forceActiveFocus()
            Controls.ScrollBar.vertical: Controls.ScrollBar {}
            delegate: TrayItemButton {
                required property int index
                width: grid.cellWidth
                onActiveFocusChanged: if (activeFocus) grid.currentIndex = index
                onMenuRequested: {
                    tray.overflowMenuItem = modelData
                    tray.openingOverflowMenu = true
                    overflow.close()
                }
            }
        }
    }
}
