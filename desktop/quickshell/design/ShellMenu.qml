import QtQuick
import QtQuick.Controls.Basic as Controls
import NewUi.Material

Controls.Menu {
    id: menu
    property Item opener

    function popupBelow(button: Item, x = button.width - width): void {
        // Let the opener handle repeat clicks before Qt can dismiss and replay them.
        closePolicy = Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutsideParent
        topInset = Theme.metrics.menuBarPopupGap
        popup(button, x, button.height)
    }

    function toggleBelow(button: Item, x = button.width - width): void {
        if (visible) dismiss()
        else popupBelow(button, x)
    }

    popupType: Controls.Popup.Window
    palette: Theme.controls
    padding: 5
    topPadding: padding + topInset
    margins: 4
    overlap: 3
    font.family: Theme.textFont
    font.pixelSize: Theme.metrics.type.body
    implicitWidth: {
        let widest = 194
        for (let i = 0; i < count; i++)
            widest = Math.max(widest, itemAt(i)?.implicitWidth ?? 0)
        return Math.ceil(widest) + leftPadding + rightPadding
    }
    delegate: ShellMenuItem {}
    background: PopupSurface {
        color: Qt.alpha(Theme.palette.surface.menu, Theme.materials.glassTintOpacity)
        PopupOpener {
            opener: menu.opener
            active: menu.visible && !!menu.opener
            onPressed: menu.dismiss()
        }
    }
}
