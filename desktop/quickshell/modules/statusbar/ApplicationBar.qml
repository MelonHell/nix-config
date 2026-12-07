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
    required property StatusPopupController popupController
    signal applicationsRequested()
    background: null
    padding: 0
    readonly property int labelGap: Theme.metrics.menuBarLabelGap
    readonly property bool menuVisible: Array.from(menus).some(menu => menu.visible)
    readonly property bool panelActive: popupController.panelContent.Window.window?.active ?? false
    property bool menuSession: false
    property Item pendingHeading: null
    spacing: 0
    height: Theme.metrics.menuBarHeight

    function beginMenuSession(): void {
        if (menuSession) return
        popupController.show(bar)
        application.beginMenu(bar, PopupFocus.activeWindowId || PopupFocus.previousWindowId)
        menuSession = true
    }

    function endMenuSession(): void {
        if (openingTimeout.running || menuVisible || !menuSession) return
        menuSession = false
        application.endMenu(bar)
        popupController.hide(bar)
    }

    function requestHeading(heading: Item): void {
        pendingHeading = heading
        beginMenuSession()
        openingTimeout.restart()
        openPendingHeading()
    }

    function openPendingHeading(): void {
        if (!pendingHeading || !panelActive) return
        PopupFocus.capture(bar)
        if (application.menuOwner !== bar || !pendingHeading.enabled || !pendingHeading.menu) {
            cancelPendingHeading()
            return
        }
        const heading = pendingHeading
        pendingHeading = null
        heading.triggered()
    }

    function cancelPendingHeading(): void {
        openingTimeout.stop()
        pendingHeading = null
        endMenuSession()
    }

    function closeMenus(): void {
        if (openingTimeout.running) cancelPendingHeading()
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

    onMenuVisibleChanged: {
        if (menuVisible) openingTimeout.stop()
        // A native hover switch closes one window before it opens the next.
        else Qt.callLater(endMenuSession)
    }
    onPanelActiveChanged: openPendingHeading()
    Timer {
        id: openingTimeout
        interval: 2000
        onTriggered: bar.cancelPendingHeading()
    }
    Component.onDestruction: {
        if (menuSession && application) application.endMenu(bar)
        popupController?.hide(bar)
    }

    delegate: Controls.MenuBarItem {
        id: heading
        readonly property bool popupActive: menu?.contentItem?.Window.window?.active ?? false
        onPopupActiveChanged: if (popupActive) PopupFocus.capture(bar)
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
        onMenuChanged: {
            if (!menu) return
            menu.topInset = Theme.metrics.menuBarPopupGap
            // The popup grab receives the second press even when it lands on the heading.
            menu.opener = heading
        }
        Connections {
            target: heading.menu
            function onAboutToShow() { bar.beginMenuSession() }
            function onOpened() { if (heading.popupActive) PopupFocus.capture(bar) }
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
            active: !!heading.menu?.visible || heading.visualFocus || bar.pendingHeading === heading
        }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton
            // KWin can cancel an existing popup grab when the panel gains focus.
            enabled: !bar.menuSession && heading.enabled && !!heading.menu
            onPressed: bar.requestHeading(heading)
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
        SessionItem { available: session.canSuspend; text: I18n.strings.sleep; onTriggered: { PopupFocus.forget(); session.suspend() } }
        SessionItem { available: session.canLock; text: I18n.strings.lockScreen; onTriggered: { PopupFocus.forget(); session.lock() } }
        SessionItem { available: session.canLogout; text: I18n.strings.logOut; onTriggered: { PopupFocus.forget(); session.requestLogout(SessionManagement.ForcePrompt) } }
        SessionItem { available: session.canReboot; text: I18n.strings.restart; onTriggered: { PopupFocus.forget(); session.requestReboot(SessionManagement.ForcePrompt) } }
        SessionItem { available: session.canShutdown; text: I18n.strings.shutDown; onTriggered: { PopupFocus.forget(); session.requestShutdown(SessionManagement.ForcePrompt) } }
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
