import QtQuick
import QtQuick.Controls.Basic as Controls
import qs.design
import qs.services

Controls.Popup {
    id: popover
    popupType: Controls.Popup.Window
    focus: true
    closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutsideParent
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

    // Popups share the focus bookkeeping: the window active before the first one comes back after the last.
    Connections {
        target: popover
        function onVisibleChanged() {
            if (popover.visible) PopupFocus.open(popover)
            else PopupFocus.close(popover)
        }
    }
    Component.onDestruction: PopupFocus.close(popover)
}
