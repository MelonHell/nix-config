pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: state
    property var primary: null
    signal wallClockChanged()

    ServiceProcess {
        command: ["shell-system-state"]
        onExited: state.primary = null
        stdout: SplitParser {
            onRead: line => {
                const update = JSON.parse(line)
                if (update.primary !== undefined) state.primary = update.primary
                if (update.clock) state.wallClockChanged()
            }
        }
    }
}
