import QtQuick
import QtQuick.Controls.Basic as Controls
import NewUi.Launcher
import Quickshell
import org.kde.plasma.private.sessions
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
    property bool menuSession: false
    spacing: 0
    height: Theme.metrics.menuBarHeight

    function beginMenuSession(): void {
        if (menuSession) return
        PopupFocus.open(bar)
        PopupFocus.adopt(application.beginMenu(bar, PopupFocus.previousWindowId))
        menuSession = true
    }

    function endMenuSession(): void {
        if (menuVisible || !menuSession) return
        menuSession = false
        application.endMenu(bar)
        PopupFocus.close(bar)
    }

    function closeMenus(): void {
        for (const menu of Array.from(menus)) {
            if (menu.visible) menu.dismiss()
        }
    }

    function windowAction(close: bool): void {
        const index = application.menuWindow(bar)
        if (!index?.valid) return
        PopupFocus.forget()
        // Let KWin choose the next window after this one is minimized or closed.
        application.tasks.requestActivate(index)
        if (close) application.tasks.requestClose(index)
        else application.tasks.requestToggleMinimized(index)
    }

    // A native hover switch closes one window before it opens the next.
    onMenuVisibleChanged: if (!menuVisible) Qt.callLater(endMenuSession)
    Component.onDestruction: {
        if (menuSession && application) application.endMenu(bar)
        PopupFocus.close(bar)
    }

    delegate: Controls.MenuBarItem {
        id: heading
        height: bar.height
        hoverEnabled: true
        padding: 0
        // Basic.MenuBarItem sets asymmetric side paddings explicitly.
        leftPadding: bar.labelGap / 2
        rightPadding: leftPadding
        implicitWidth: implicitContentWidth + leftPadding + rightPadding
        font: Theme.fontOf(menu === systemMenu ? Theme.type.barSymbol : Theme.type.body,
            menu === current ? Theme.type.weight.bold : Theme.type.weight.medium)
        Accessible.name: menu === systemMenu ? I18n.strings.systemMenu : text
        // Wayland places the popup at the edge of the heading. Inset its glass
        // and content together so that the gap also stays outside the blur region.
        onMenuChanged: {
            if (!menu) return
            menu.topInset = Theme.metrics.menuBarPopupGap
            // The popup grab receives the second press even when it lands on the heading.
            menu.opener = heading
        }
        Connections {
            target: heading.menu
            function onAboutToShow() { bar.beginMenuSession() }
        }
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
                color: Theme.palette.text.label
            }
        }
        background: BarButtonBackground {
            active: !!heading.menu?.visible || heading.visualFocus
        }
    }
    SessionManagement { id: session }
    component SessionItem: ShellMenuItem {
        required property bool available
        visible: available
        height: visible ? implicitHeight : 0
    }
    ShellMenu {
        id: systemMenu
        title: "\uf8ff"
        ShellMenuItem { text: I18n.strings.aboutComputer; onTriggered: ApplicationLauncher.launch("org.kde.kinfocenter") }
        ShellMenuSeparator {}
        ShellMenuItem { text: I18n.strings.systemSettings; onTriggered: ApplicationLauncher.launch("systemsettings") }
        ShellMenuItem { text: I18n.strings.applications; onTriggered: bar.applicationsRequested() }
        ShellMenuSeparator {}
        SessionItem { available: session.canSuspend; text: I18n.strings.sleep; onTriggered: session.suspend() }
        SessionItem { available: session.canLock; text: I18n.strings.lockScreen; onTriggered: session.lock() }
        SessionItem { available: session.canLogout; text: I18n.strings.logOut; onTriggered: session.requestLogoutPrompt() }
        SessionItem { available: session.canReboot; text: I18n.strings.restart; onTriggered: session.requestReboot() }
        SessionItem { available: session.canShutdown; text: I18n.strings.shutDown; onTriggered: session.requestShutdown() }
    }
    ShellMenu {
        id: current
        title: bar.application.name || I18n.strings.desktop
        ShellMenuItem {
            text: bar.application.hasWindow ? I18n.strings.minimize : I18n.strings.openInDolphin
            onTriggered: {
                if (bar.application.hasWindow) bar.windowAction(false)
                else ApplicationLauncher.launch("org.kde.dolphin")
            }
        }
        ShellMenuItem {
            visible: bar.application.hasWindow
            height: visible ? implicitHeight : 0
            text: I18n.strings.closeWindow
            onTriggered: bar.windowAction(true)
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
