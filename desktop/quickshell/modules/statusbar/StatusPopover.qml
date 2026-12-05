import QtQuick
import QtQuick.Controls.Basic as Controls
import qs.design

Controls.Popup {
    popupType: Controls.Popup.Window
    focus: true
    padding: 12
    topInset: Theme.metrics.menuBarPopupGap
    topPadding: padding + topInset
    margins: 4
    x: parent.width - width
    y: 0
    palette: Theme.controls
    font.family: Theme.textFont
    font.pixelSize: Theme.metrics.type.body
    background: PopupSurface {}
}
