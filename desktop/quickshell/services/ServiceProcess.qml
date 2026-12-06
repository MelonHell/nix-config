import QtQuick
import Quickshell.Io

// Long-lived helpers should recover independently of the desktop session.
Process {
    id: helper
    running: true
    property int retryDelay: 2000
    // FailedToStart also changes running, but does not emit exited.
    onRunningChanged: {
        if (running) {
            retry.stop()
        } else {
            stable.stop()
            retry.interval = retryDelay
            retryDelay = Math.min(retryDelay * 2, 60000)
            retry.restart()
        }
    }
    onStarted: stable.restart()
    readonly property Timer retry: Timer {
        onTriggered: helper.running = true
    }
    readonly property Timer stable: Timer {
        interval: 60000
        onTriggered: helper.retryDelay = 2000
    }
}
