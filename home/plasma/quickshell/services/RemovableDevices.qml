pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: devices

    property var drives: []
    property var operations: ({})
    property var feedback: null

    function request(operation, drive, volume = null) {
        if (!bridge.running || operations[drive.id]) return
        operations = Object.assign({}, operations, {[drive.id]: {operation, label: drive.label}})
        feedback = null
        bridge.write(JSON.stringify({operation, id: drive.id, volume: volume?.id}) + "\n")
    }

    Timer {
        id: feedbackTimer
        interval: 8000
        onTriggered: devices.feedback = null
    }

    Timer {
        id: retry
        interval: 2000
        onTriggered: bridge.running = true
    }

    Process {
        id: bridge
        command: ["shell-removable-devices"]
        stdinEnabled: true
        running: true
        onExited: {
            devices.drives = []
            const operation = Object.values(devices.operations)[0]
            if (operation) {
                devices.feedback = {operation: operation.operation, label: operation.label, status: "changed"}
                feedbackTimer.restart()
            }
            devices.operations = {}
            retry.restart()
        }
        stdout: SplitParser {
            onRead: line => {
                const message = JSON.parse(line)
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
            }
        }
    }
}
