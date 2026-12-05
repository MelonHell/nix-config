import QtQuick
import QtQuick.Controls.Basic as Controls
import NewUi.Launcher
import Quickshell
import qs.design
import qs.i18n
import qs.services

Controls.MenuBar {
    id: bar
    required property ApplicationMenu application
    signal applicationsRequested()
    background: null
    padding: 0
    readonly property int labelGap: Theme.metrics.menuBarLabelGap
    readonly property bool menuVisible: Array.from(menus).some(menu => menu.visible)
    spacing: 0
    height: Theme.metrics.menuBarHeight

    delegate: Controls.MenuBarItem {
        id: heading
        height: bar.height
        hoverEnabled: true
        padding: 0
        // Basic.MenuBarItem sets asymmetric side paddings explicitly.
        leftPadding: bar.labelGap / 2
        rightPadding: leftPadding
        implicitWidth: implicitContentWidth + leftPadding + rightPadding
        font.family: Theme.textFont
        font.pixelSize: menu === systemMenu ? 20 : 13
        font.weight: menu === current ? Font.Bold : Font.Medium
        Accessible.name: menu === systemMenu ? I18n.strings.systemMenu : text
        // Wayland places the popup at the edge of the heading. Inset its glass
        // and content together so that the gap also stays outside the blur region.
        onMenuChanged: if (menu) menu.topInset = Theme.metrics.menuBarPopupGap
        contentItem: Item {
            implicitWidth: Math.ceil(metrics.tightBoundingRect.width)
            TextMetrics { id: metrics; text: heading.text; font: heading.font }
            Text {
                // Use ink bounds for horizontal spacing. All words share a text baseline.
                // The standalone Apple glyph is centered optically in its own cell.
                x: Math.round((parent.width - metrics.tightBoundingRect.width) / 2 - metrics.tightBoundingRect.x)
                y: heading.menu === systemMenu
                    ? Math.floor((parent.height - metrics.tightBoundingRect.height) / 2 - metrics.tightBoundingRect.y - baselineOffset)
                    : Theme.menuBarBaseline - baselineOffset
                text: heading.text
                textFormat: Text.PlainText
                font: heading.font
                color: Theme.colors.barText
            }
        }
        background: BarButtonBackground {
            active: !!heading.menu?.visible
        }
    }
    function sessionPrompt(method) {
        Quickshell.execDetached(["busctl", "--user", "call", "org.kde.LogoutPrompt", "/LogoutPrompt", "org.kde.LogoutPrompt", method])
    }
    ShellMenu {
        id: systemMenu
        title: "\uf8ff"
        ShellMenuItem { text: I18n.strings.aboutComputer; onTriggered: ApplicationLauncher.launch("org.kde.kinfocenter") }
        ShellMenuSeparator {}
        ShellMenuItem { text: I18n.strings.systemSettings; onTriggered: ApplicationLauncher.launch("systemsettings") }
        ShellMenuItem { text: I18n.strings.applications; onTriggered: bar.applicationsRequested() }
        ShellMenuSeparator {}
        ShellMenuItem { text: I18n.strings.lockScreen; onTriggered: Quickshell.execDetached(["busctl", "--user", "call", "org.freedesktop.ScreenSaver", "/ScreenSaver", "org.freedesktop.ScreenSaver", "Lock"]) }
        ShellMenuItem { text: I18n.strings.logOut; onTriggered: bar.sessionPrompt("promptLogout") }
        ShellMenuItem { text: I18n.strings.restart; onTriggered: bar.sessionPrompt("promptReboot") }
        ShellMenuItem { text: I18n.strings.shutDown; onTriggered: bar.sessionPrompt("promptShutDown") }
    }
    ShellMenu {
        id: current
        title: bar.application.name || I18n.strings.desktop
        ShellMenuItem {
            text: bar.application.hasWindow ? I18n.strings.minimize : I18n.strings.openInDolphin
            onTriggered: {
                if (bar.application.hasWindow) bar.application.tasks.requestToggleMinimized(bar.application.tasks.activeTask)
                else ApplicationLauncher.launch("org.kde.dolphin")
            }
        }
        ShellMenuItem {
            visible: bar.application.hasWindow
            height: visible ? implicitHeight : 0
            text: I18n.strings.closeWindow
            onTriggered: bar.application.tasks.requestClose(bar.application.tasks.activeTask)
        }
    }
    Instantiator {
        model: bar.application.hasWindow ? 0 : 3
        delegate: DesktopMenu {
            required property int index
            section: index
            onApplicationsRequested: bar.applicationsRequested()
        }
        onObjectAdded: (index, menu) => bar.insertMenu(2 + index, menu)
        onObjectRemoved: (index, menu) => bar.removeMenu(menu)
    }
    ScriptModel {
        id: headings
        objectProp: "id"
        values: bar.application.headings.filter(item => item.visible && item.submenu)
    }
    Instantiator {
        model: headings
        delegate: ExportedMenu {
            required property var modelData
            title: modelData.text
            enabled: modelData.enabled
            application: bar.application
            generation: bar.application.version
            nodeId: modelData.id
        }
        onObjectAdded: (index, menu) => bar.insertMenu(2 + index, menu)
        onObjectRemoved: (index, menu) => bar.removeMenu(menu)
    }
}
