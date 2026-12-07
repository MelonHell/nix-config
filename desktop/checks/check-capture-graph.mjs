import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
import { pathToFileURL } from "node:url"

const source = process.argv[2] ? pathToFileURL(process.argv[2]) : new URL("../quickshell/services/CaptureGraph.mjs", import.meta.url)
const fixture = process.argv[3] ?? new URL("fixtures/capture-graph.json", import.meta.url)
const { captureGraph } = await import(source)
const [initial, cameraRemoved, screenRestored] = JSON.parse(readFileSync(fixture, "utf8"))
const graph = captureGraph(id => id === "org.example.Call" ? "Call" : "",
    executable => executable === "recorder" ? "Recorder" : "")

assert.equal(graph.update(initial), true)
assert.deepEqual(graph.details(), { microphone: ["Call"], camera: ["Camera app"], screen: [] })
assert.equal(graph.update(cameraRemoved), true)
assert.deepEqual(graph.details(), { microphone: ["Call"], camera: [], screen: [] })
assert.equal(graph.update(screenRestored), true)
assert.deepEqual(graph.details(), { microphone: ["Call"], camera: [], screen: ["Recorder"] })
assert.deepEqual(graph.reset(), { microphone: [], camera: [], screen: [] })
assert.equal(graph.update([{ id: 200, info: null }]), false)

const cameraStream = pid => [
    { id: 1, type: "PipeWire:Interface:Node", info: { props: { "media.class": "Video/Source", "device.api": "v4l2" } } },
    { id: 2, type: "PipeWire:Interface:Node", info: { props: { "media.class": "Stream/Input/Video", "application.name": "Viewer", "application.process.id": pid } } },
    { id: 3, type: "PipeWire:Interface:Link", info: { state: "active", "output-node-id": 1, "input-node-id": 2, "output-port-id": 0 } },
]
const own = captureGraph(() => "", () => "", 4242)
own.update(cameraStream(4242))
assert.deepEqual(own.details(), { microphone: [], camera: [], screen: [] })
own.reset()
own.update(cameraStream(1))
assert.deepEqual(own.details(), { microphone: [], camera: ["Viewer"], screen: [] })
