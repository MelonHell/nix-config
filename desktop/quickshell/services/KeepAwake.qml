pragma Singleton

import QtQuick
import Quickshell
import org.kde.plasma.private.batterymonitor

// PowerDevil's own inhibition: it holds the sleep and screen-saver inhibitors on the shell's D-Bus connection.
Singleton {
    id: keepAwake

    readonly property bool active: control.isManuallyInhibited
    readonly property bool failed: control.isManuallyInhibitedError
    // A second request before PowerDevil answers would leave the first inhibitor held with the tile off.
    property bool waiting: false

    function toggle(reason: string): void {
        if (waiting)
            return
        waiting = true
        settle.restart()
        control.isManuallyInhibitedError = false
        if (active) control.uninhibit()
        else control.inhibit(reason)
    }

    onActiveChanged: waiting = false
    onFailedChanged: {
        if (!failed)
            return
        waiting = false
        // The cause may be gone by now; show a retry only for a while.
        forget.restart()
    }

    // The plugin reports nothing if PowerDevil never answers.
    Timer {
        id: settle
        interval: 5000
        onTriggered: keepAwake.waiting = false
    }

    Timer {
        id: forget
        interval: 10000
        onTriggered: control.isManuallyInhibitedError = false
    }

    InhibitionControl {
        id: control
        // The shell shows its own state; Plasma's OSD would duplicate it.
        isSilent: true
    }
}
