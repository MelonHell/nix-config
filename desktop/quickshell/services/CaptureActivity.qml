pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: activity

    readonly property bool microphoneActive: details.microphone.length > 0
    readonly property bool cameraActive: details.camera.length > 0
    readonly property bool screenActive: details.screen.length > 0
    readonly property bool active: microphoneActive || cameraActive || screenActive
    readonly property var details: graph.details

    QtObject {
        id: graph

        readonly property string interfacePrefix: "PipeWire:Interface:"
        readonly property var objects: new Map()
        property var details: emptyDetails()

        function emptyDetails() {
            return { microphone: [], camera: [], screen: [] }
        }

        function props(id) {
            return objects.get(Number(id))?.info?.props ?? {}
        }

        function enabled(value) {
            return value === true || value === "true"
        }

        // The shell's own dock and preview thumbnails consume KWin screencasts; they are not an outside capture.
        function isOwnStream(target) {
            const pid = target["application.process.id"] ?? props(target["client.id"])["application.process.id"]
            return Number(pid) === Quickshell.processId
        }

        function captureKind(source, target, port) {
            const sourceClass = source["media.class"]
            const targetClass = target["media.class"]
            if (enabled(port["port.monitor"]) || enabled(target["stream.capture.sink"]))
                return ""

            const device = props(source["device.id"])
            const api = source["device.api"] || device["device.api"]
            if (sourceClass === "Audio/Source" && targetClass === "Stream/Input/Audio") {
                const category = target["media.category"]
                if (category === "Monitor" || category === "Manager"
                        || target["media.name"]?.toLowerCase() === "peak detect"
                        || enabled(source["node.virtual"])
                        || source["node.name"]?.endsWith(".monitor"))
                    return ""
                return api === "alsa" || api === "bluez5" ? "microphone" : ""
            }

            const client = props(source["client.id"])
            const name = source["media.name"] || source["node.name"] || ""
            const binary = client["application.process.binary"] || source["application.process.binary"]
            // KWin publishes an output stream even without a Screen media role.
            // Older streams have no media class until their video format is negotiated.
            if (name.startsWith("kwin-screencast-")
                    && (!sourceClass || sourceClass === "Stream/Output/Video" || sourceClass === "Video/Source")
                    && (binary === "kwin_wayland" || binary === ".kwin_wayland-wrapped"))
                return "screen"

            if ((sourceClass === "Video/Source" || sourceClass === "Stream/Output/Video")
                    && (api === "v4l2" || api === "libcamera" || source["media.role"] === "Camera"))
                return "camera"
            return ""
        }

        function labelFor(source, target, kind) {
            const client = props(target["client.id"])
            const appId = target["application.id"] || client["application.id"]
            const appName = target["application.name"] || client["application.name"]
            const binary = client["application.process.binary"] || target["application.process.binary"]
            const desktopName = typeof appId === "string"
                ? DesktopEntries.byId(appId.replace(/\.desktop$/, ""))?.name : ""
            if (desktopName)
                return desktopName

            // Nix wrappers can become the automatic PipeWire application name.
            // Use the launcher name only for an unambiguous executable match.
            const wrapper = typeof binary === "string" && /^\.([^/]+)-wrapped$/.exec(binary)
            if (wrapper && (!appName || appName === binary)) {
                const matches = DesktopEntries.applications.values.filter(entry => {
                    const executable = entry.command[0] || ""
                    return executable.startsWith("/nix/store/") && executable.endsWith("/bin/" + wrapper[1])
                })
                if (matches.length === 1 && matches[0].name)
                    return matches[0].name
            }

            // The compositor's stream name may identify a captured window.
            const label = appName || appId || binary || (kind === "screen" ? "" : source["node.description"]) || ""
            return typeof label === "string" ? label.trim() : ""
        }

        function update(batch) {
            const trackedTypes = ["Node", "Port", "Client", "Device", "Link"]
            let changed = false
            for (const object of batch) {
                if (object.info === null) {
                    changed = objects.delete(object.id) || changed
                } else if (object.type?.startsWith(interfacePrefix)
                        && trackedTypes.includes(object.type.slice(interfacePrefix.length))) {
                    // Node parameter arrays describe formats and controls, which
                    // are irrelevant to the lifetime of a capture link.
                    delete object.info.params
                    objects.set(object.id, object)
                    changed = true
                }
            }
            if (changed)
                refreshDetails()
        }

        function refreshDetails() {
            const next = emptyDetails()
            for (const object of objects.values()) {
                if (object.type !== interfacePrefix + "Link" || object.info.state !== "active")
                    continue
                const link = object.info
                const port = props(link["output-port-id"])
                const source = props(link["output-node-id"])
                const target = props(link["input-node-id"])
                if (isOwnStream(target))
                    continue
                const kind = captureKind(source, target, port)
                if (!kind)
                    continue
                const label = labelFor(source, target, kind)
                if (!next[kind].includes(label))
                    next[kind].push(label)
            }
            for (const labels of Object.values(next))
                labels.sort()
            if (JSON.stringify(next) !== JSON.stringify(details))
                details = next
        }
    }

    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { graph.refreshDetails() }
    }

    ServiceProcess {
        id: monitor
        command: ["pw-dump", "--monitor", "--no-colors"]
        // Consecutive unparsable batches; the restart below resyncs from a full dump, so back off instead of spinning.
        property int badBatches: 0

        stderr: SplitParser { onRead: line => console.warn("pw-dump:", line) }

        stdout: SplitParser {
            // JSON strings escape newlines and nested arrays are indented.
            // Only a complete top-level monitor batch ends with this delimiter.
            splitMarker: "\n]\n"
            onRead: batch => {
                if (!batch.trim())
                    return
                try {
                    graph.update(JSON.parse(batch + "\n]"))
                    monitor.badBatches = 0
                    monitor.retry.interval = 2000
                } catch (error) {
                    console.warn("Capture activity: invalid PipeWire monitor batch", error)
                    monitor.retry.interval = Math.min(60000, 2000 * 2 ** ++monitor.badBatches)
                    monitor.running = false
                }
            }
        }

        onExited: {
            graph.objects.clear()
            graph.details = graph.emptyDetails()
        }
    }
}
