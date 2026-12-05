pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    readonly property bool active: state.acquired && lease.running
    readonly property bool pending: state.requested ? !active : lease.running
    readonly property bool failed: state.failed

    function toggle(): void {
        if (pending)
            return

        state.failed = false
        state.requested = !active
        lease.running = state.requested
    }

    QtObject {
        id: state

        property bool requested: false
        property bool acquired: false
        property bool failed: false
    }

    Process {
        id: lease

        command: ["shell-keep-awake"]
        // FailedToStart emits runningChanged without emitting exited.
        onRunningChanged: {
            if (running)
                return

            state.acquired = false
            state.failed = state.requested
            state.requested = false
        }

        stdout: SplitParser {
            onRead: line => {
                if (line === "active" && state.requested && lease.running)
                    state.acquired = true
            }
        }
        stderr: SplitParser {
            onRead: line => console.warn(line)
        }
    }
}
