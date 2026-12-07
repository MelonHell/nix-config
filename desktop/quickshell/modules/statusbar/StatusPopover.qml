import QtQuick
import QtQuick.Controls.Basic as Controls
import NewUi.Material
import qs.design
import qs.services

Controls.Popup {
    id: popup
    required property StatusPopoverAnchor anchorItem
    readonly property StatusPopupController controller: anchorItem?.controller ?? null
    property real preferredWidth: implicitWidth
    property bool closeOnOpener: true
    popupType: Controls.Popup.Window
    focus: true
    closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutsideParent
    padding: 12
    topInset: Theme.metrics.menuBarPopupGap
    topPadding: padding + topInset
    margins: controller?.edge ?? 4
    width: Math.min(preferredWidth, controller?.availableWidth ?? preferredWidth)
    // Qt Wayland positions Popup.Window from the native anchor rectangle.
    parent: nativeAnchor
    x: 0
    y: 0
    palette: Theme.controls
    font.family: Theme.textFont
    font.pixelSize: Theme.metrics.type.body
    background: PopupSurface {
        PopupOpener {
            opener: popup.anchorItem?.button ?? null
            active: popup.closeOnOpener && popup.visible && !!popup.anchorItem?.button
            onPressed: popup.close()
        }
    }
    Item {
        id: nativeAnchor
        parent: popup.anchorItem
        x: popup.anchorItem?.popupX(popup.width) ?? 0
        width: 1
        height: 1
    }
    onAboutToShow: controller?.show(popup)
    onClosed: controller?.hide(popup)
    Component.onDestruction: {
        controller?.hide(popup)
        PopupFocus.close(popup)
    }
    Connections {
        target: popup.controller
        function onScreenChanged() {
            if (!popup.controller.screen && popup.visible) popup.close()
        }
    }
    // Popups share the focus bookkeeping: the window active before the first one comes back after the last.
    Connections {
        target: popup
        function onVisibleChanged() {
            if (popup.visible) PopupFocus.open(popup)
            else PopupFocus.close(popup)
        }
    }
}
