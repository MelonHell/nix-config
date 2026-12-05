pragma Singleton
import QtQuick
import "Appearance.mjs" as Appearance

QtObject {
    id: theme
    readonly property var metrics: Appearance.default.metrics
    readonly property var scheme: Appearance.default.schemes[Appearance.default.defaultScheme]
    readonly property var palette: scheme.palette
    readonly property var materials: scheme.materials
    readonly property string textFont: Appearance.default.fonts.text
    readonly property int menuBarBaseline: metrics.menuBarHeight - metrics.menuBarBaselineInset
    readonly property ShellPalette controls: ShellPalette { tokens: theme.palette }
}
