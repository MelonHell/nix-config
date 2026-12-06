import QtQuick
import Quickshell.Io

// Long-lived helpers recover independently of the desktop session.
// The restart delay is 2 s, doubles up to 30 s, and starts over once a run lasted that long.
Process {
    id: helper
    running: true

    readonly property int maxDelay: 30000
    property int failures: 0
    // The moment of the last attempt: a binary that cannot start never reports started.
    property double startedAt: Date.now()

    // A default stderr reader keeps Quickshell from closing the channel and losing helper tracebacks.
    stderr: SplitParser { onRead: line => console.warn(helper.command[0] + ":", line) }
    onExited: (code, status) => console.warn(helper.command[0], "exited with code", code, "status", status)
    Component.onCompleted: startedAt = Date.now()
    // FailedToStart also changes running, but does not emit exited.
    onRunningChanged: {
        if (running)
            return
        failures = Date.now() - startedAt >= maxDelay ? 1 : failures + 1
        retry.interval = Math.min(maxDelay, 1000 * 2 ** failures)
        console.warn(command[0], "stopped, restarting in", retry.interval / 1000, "s")
        retry.restart()
    }
    readonly property Timer retry: Timer {
        interval: 2000
        onTriggered: {
            helper.startedAt = Date.now()
            helper.running = true
        }
    }
}
