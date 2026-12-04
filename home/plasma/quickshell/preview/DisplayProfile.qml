import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: profile
    required property bool referenceMode
    onReferenceModeChanged: displayProfile.schedule()
    Process {
        id: displayProfile
        readonly property string helper: Quickshell.env("NEW_UI_PREVIEW_DISPLAY") || ""
        property bool pending: false
        function schedule() {
            if (helper) { pending = true; displayTimer.restart() }
        }
        onExited: (code, status) => {
            if (code !== 0) console.warn("Preview display setup failed with exit code", code)
            if (pending) displayTimer.restart()
        }
        Component.onCompleted: schedule()
    }
    Timer {
        id: displayTimer
        interval: 120
        onTriggered: {
            if (displayProfile.running || !displayProfile.pending) return
            displayProfile.pending = false
            displayProfile.command = [displayProfile.helper, profile.referenceMode ? "reference" : "restore"]
            displayProfile.running = true
        }
    }
    Connections {
        target: Quickshell
        function onScreensChanged() { displayProfile.schedule() }
    }
}
