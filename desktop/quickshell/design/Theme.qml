pragma Singleton
import QtQuick
import "Appearance.mjs" as Appearance

QtObject {
    id: theme
    readonly property var metrics: Appearance.default.metrics
    readonly property var scheme: Appearance.default.schemes[Appearance.default.defaultScheme]
    readonly property var colors: scheme.shell
    readonly property string textFont: Appearance.default.fonts.text
    readonly property int menuBarBaseline: metrics.menuBarHeight - metrics.menuBarBaselineInset
    readonly property ShellPalette controls: ShellPalette { colors: theme.colors }
}
