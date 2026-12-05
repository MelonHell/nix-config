pragma Singleton
import QtQuick
import "./Appearance.mjs" as Appearance

QtObject {
    readonly property var scheme: Appearance.default.schemes[Appearance.default.defaultScheme]
    readonly property var colors: scheme.session
    readonly property var palette: scheme.palette
    readonly property var materials: scheme.materials
    readonly property var fonts: Appearance.default.fonts
    readonly property var metrics: Appearance.default.metrics
    readonly property var layout: metrics.session
}
