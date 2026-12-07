pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: service

    // Per desktop id: the badge, progress and urgency the helper reports.
    property var states: ({})

    ServiceProcess {
        command: ["dock-indicators"]
        onExited: service.states = ({})
        stdout: SplitParser {
            onRead: line => {
                try {
                    service.states = JSON.parse(line)
                } catch (error) {
                    console.warn("Dock indicators: invalid helper output", error)
                }
            }
        }
    }
}
