import QtQuick
import QtQuick.Controls.Basic as Controls

Controls.Menu {
    id: menu
    popupType: Controls.Popup.Window
    palette: Theme.controls
    padding: 5
    topPadding: padding + topInset
    margins: 4
    overlap: 3
    font.family: Theme.textFont
    font.pixelSize: 13
    implicitWidth: {
        let widest = 194
        for (let i = 0; i < count; i++)
            widest = Math.max(widest, itemAt(i)?.implicitWidth ?? 0)
        return Math.ceil(widest) + leftPadding + rightPadding
    }
    delegate: ShellMenuItem {}
    background: MenuSurface {}
}
