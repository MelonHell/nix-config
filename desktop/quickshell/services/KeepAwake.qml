pragma Singleton

import QtQuick
import Quickshell
import org.kde.plasma.private.batterymonitor

// PowerDevil's own inhibition: it holds the sleep and screen-saver inhibitors on the shell's D-Bus connection.
Singleton {
    readonly property bool active: control.isManuallyInhibited
    readonly property bool failed: control.isManuallyInhibitedError

    function toggle(reason: string): void {
        control.isManuallyInhibitedError = false
        if (active) control.uninhibit()
        else control.inhibit(reason)
    }

    InhibitionControl {
        id: control
        // The shell shows its own state; Plasma's OSD would duplicate it.
        isSilent: true
    }
}
