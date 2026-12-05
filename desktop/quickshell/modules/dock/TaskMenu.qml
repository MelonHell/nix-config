import QtQuick
import QtQml.Models
import QtQuick.Shapes
import NewUi.Launcher
import NewUi.Material
import qs.design
import qs.i18n

DockMenu {
    id: menu
    required property TaskTile taskTile
    readonly property var desktopActions: taskTile.desktop?.actions ?? []
    readonly property bool canLaunch: taskTile.model.CanLaunchNewInstance || taskTile.model.IsLauncher
    readonly property int pointerHeight: 8
    property bool shiftHeld: false
    property var commands: ({})
    dock: taskTile.dock
    bottomPadding: padding + pointerHeight

    function popupForTile(tile: Item, modifiers: int) {
        shiftHeld = !!(modifiers & Qt.ShiftModifier)
        commands = dock.taskService.windowCommands(taskTile.index)
        popup(tile, Math.round(taskTile.tooltipAnchor.x - implicitWidth / 2), -implicitHeight - 5)
    }

    function updateShift(event) {
        shiftHeld = !!(event.modifiers & Qt.ShiftModifier)
    }

    // The popup itself receives keys before any menu row has focus.
    Connections {
        target: menu.contentItem?.parent?.Keys ?? null
        function onPressed(event) { menu.updateShift(event) }
        function onReleased(event) { menu.updateShift(event) }
    }

    Connections {
        target: menu.taskTile.tasks
        enabled: menu.visible
        function onDataChanged() { Qt.callLater(menu.refreshCommands) }
        function onCountChanged() { Qt.callLater(menu.refreshCommands) }
        function onModelReset() { Qt.callLater(menu.refreshCommands) }
    }

    function refreshCommands() {
        if (visible) commands = dock.taskService.windowCommands(taskTile.index)
    }

    background: Item {
        id: surface
        readonly property real bodyHeight: height - menu.pointerHeight
        readonly property real radius: Theme.metrics.menuRadius
        readonly property real tip: Math.max(radius + 10, Math.min(width - radius - 10, menu.taskTile.tooltipAnchor.x - menu.x))

        PopupBlur {
            width: surface.width
            height: surface.bodyHeight
            radius: surface.radius
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: 1
                strokeColor: Theme.palette.state.strongBorder
                fillColor: Qt.alpha(Theme.palette.surface.menu, Theme.materials.glassTintOpacity)
                joinStyle: ShapePath.RoundJoin
                PathSvg {
                    path: {
                        const right = surface.width - 0.5
                        const bottom = surface.bodyHeight - 0.5
                        const radius = surface.radius
                        const tip = surface.tip
                        return `M ${radius} 0.5 H ${right - radius} Q ${right} 0.5 ${right} ${radius}
                        V ${bottom - radius} Q ${right} ${bottom} ${right - radius} ${bottom}
                        H ${tip + 8} L ${tip + 1} ${surface.height - 1.5} Q ${tip} ${surface.height - 0.5} ${tip - 1} ${surface.height - 1.5}
                        L ${tip - 8} ${bottom} H ${radius} Q 0.5 ${bottom} 0.5 ${bottom - radius}
                        V ${radius} Q 0.5 0.5 ${radius} 0.5 Z`
                    }
                }
            }
        }
    }

    component WindowCommand: ShellMenuItem {
        id: command
        required property string normalText
        required property string alternateText
        text: menu.shiftHeld ? alternateText : normalText
        implicitWidth: leftPadding + rightPadding + Math.max(normalLabel.advanceWidth, alternateLabel.advanceWidth)
        TextMetrics { id: normalLabel; font: command.font; text: command.normalText }
        TextMetrics { id: alternateLabel; font: command.font; text: command.alternateText }
    }

    ShellMenuItem {
        text: I18n.strings.newWindow
        visible: menu.canLaunch
        height: visible ? implicitHeight : 0
        onTriggered: menu.taskTile.tasks.requestNewInstance(menu.taskTile.task())
    }
    Instantiator {
        model: menu.desktopActions
        onObjectAdded: (index, item) => menu.insertItem(index + 1, item)
        onObjectRemoved: (index, item) => menu.removeItem(item)
        ShellMenuItem {
            required property var modelData
            text: modelData.name
            onTriggered: ApplicationLauncher.launch(menu.taskTile.desktopId, modelData.id)
        }
    }
    ShellMenuSeparator {
        visible: menu.canLaunch || menu.desktopActions.length > 0
        height: visible ? implicitHeight : 0
    }
    ShellMenu {
        id: options
        title: I18n.strings.options
        Connections {
            target: options.contentItem?.parent?.Keys ?? null
            function onPressed(event) { menu.updateShift(event) }
            function onReleased(event) { menu.updateShift(event) }
        }
        ShellMenuItem {
            text: menu.taskTile.pinned ? I18n.strings.unpin : I18n.strings.pin
            enabled: !!String(menu.taskTile.launcher || "")
            onTriggered: {
                if (menu.taskTile.pinned) menu.taskTile.tasks.requestRemoveLauncher(menu.taskTile.launcher)
                else menu.taskTile.tasks.requestAddLauncher(menu.taskTile.launcher)
            }
        }
        ShellMenuItem {
            text: menu.taskTile.separatorAfter ? I18n.strings.removeSeparator : I18n.strings.addSeparator
            visible: menu.taskTile.pinned
            height: visible ? implicitHeight : 0
            onTriggered: {
                const url = String(menu.taskTile.launcher)
                menu.dock.prefs.separators = menu.taskTile.separatorAfter
                    ? menu.dock.prefs.separators.filter(value => value !== url) : [...menu.dock.prefs.separators, url]
            }
        }
        ShellMenuItem { text: I18n.strings.dockSettings; onTriggered: menu.dock.configure() }
    }
    ShellMenuSeparator {
        visible: menu.taskTile.running
        height: visible ? implicitHeight : 0
    }
    ShellMenuItem {
        text: I18n.strings.showAllWindows
        visible: menu.taskTile.running
        height: visible ? implicitHeight : 0
        onTriggered: Qt.callLater(menu.taskTile.showWindows)
    }
    WindowCommand {
        normalText: I18n.strings.hide
        alternateText: I18n.strings.hideOthers
        visible: menu.taskTile.running
        height: visible ? implicitHeight : 0
        enabled: menu.shiftHeld ? (menu.commands.hideOthers ?? false) : (menu.commands.hide ?? false)
        onTriggered: menu.dock.taskService.hideWindows(menu.taskTile.index, menu.shiftHeld)
    }
    WindowCommand {
        normalText: I18n.strings.quit
        alternateText: I18n.strings.forceQuit
        visible: menu.taskTile.running
        height: visible ? implicitHeight : 0
        enabled: menu.shiftHeld ? (menu.commands.forceQuit ?? false) : (menu.commands.quit ?? false)
        onTriggered: menu.dock.taskService.quitWindows(menu.taskTile.index, menu.shiftHeld)
    }
}
