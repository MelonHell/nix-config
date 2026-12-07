import QtQuick
import qs.design
import qs.services

PopoverHost {
    id: controller
    property var owners: []
    readonly property bool held: owners.length > 0

    // Tracks which popups are open on this panel; the window focus bookkeeping is shared in PopupFocus.
    function show(owner): void {
        if (!owners.includes(owner)) owners = [...owners, owner]
    }

    function hide(owner): void {
        owners = owners.filter(entry => entry !== owner)
    }

    // Popups share the focus bookkeeping: the window active before the first one comes back after the last.
    onPopoverShown: popover => {
        show(popover)
        PopupFocus.open(popover)
    }
    onPopoverHidden: popover => {
        hide(popover)
        PopupFocus.close(popover)
    }
    // A popover destroyed before its popup reports closing must not leave PopupFocus waiting for it.
    Component.onDestruction: owners.forEach(owner => PopupFocus.close(owner))
}
