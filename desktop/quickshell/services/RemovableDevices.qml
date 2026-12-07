pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Sequoia.Launcher

Singleton {
    id: devices

    property var drives: []
    property var operations: ({})
    property var feedback: null
    // The mount point handed to the file manager; its failure replaces the "opened" feedback.
    property url openingUrl

    function request(operation, drive, volume = null) {
        if (!bridge.running || operations[drive.id]) return
        operations = Object.assign({}, operations, {[drive.id]: {operation, label: drive.label}})
        feedback = null
        bridge.write(JSON.stringify({operation, id: drive.id, volume: volume?.id}) + "\n")
    }

    Connections {
        target: ApplicationLauncher
        function onOpenFailed(url, error) {
            if (devices.feedback?.status !== "opened" || url != devices.openingUrl)
                return
            devices.feedback = Object.assign({}, devices.feedback, {status: "failed", detail: error})
            feedbackTimer.restart()
        }
    }

    Timer {
        id: feedbackTimer
        interval: 8000
        onTriggered: devices.feedback = null
    }

    ServiceProcess {
        id: bridge
        command: ["shell-removable-devices"]
        stdinEnabled: true
        onExited: {
            devices.drives = []
            const lost = Object.values(devices.operations)
            if (lost.length > 0) {
                devices.feedback = {operation: lost[0].operation, label: lost.map(item => item.label).join(", "), status: "changed"}
                feedbackTimer.restart()
            }
            devices.operations = {}
        }
        stdout: SplitParser {
            onRead: line => {
                let message
                try {
                    message = JSON.parse(line)
                } catch (error) {
                    console.warn("Removable devices: invalid helper output", error)
                    return
                }
                if (message.drives !== undefined) {
                    devices.drives = message.drives
                    return
                }
                const operation = devices.operations[message.id]
                if (!operation || message.status === "working") return
                const operations = Object.assign({}, devices.operations)
                delete operations[message.id]
                devices.operations = operations
                devices.feedback = Object.assign({}, operation, message)
                feedbackTimer.restart()
                // The helper mounts; the default file manager opens the mount point.
                if (message.uri) {
                    devices.openingUrl = message.uri
                    ApplicationLauncher.open(message.uri)
                }
            }
        }
    }
}
