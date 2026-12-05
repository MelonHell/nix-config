import QtQuick
import Quickshell.Io

// Long-lived helpers should recover independently of the desktop session.
Process {
    id: helper
    running: true
    // FailedToStart also changes running, but does not emit exited.
    onRunningChanged: if (!running) retry.restart()
    readonly property Timer retry: Timer {
        interval: 2000
        onTriggered: helper.running = true
    }
}
