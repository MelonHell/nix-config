pragma Singleton
import QtQuick
import "Appearance.mjs" as Appearance

QtObject {
    id: theme
    property bool highContrast: false
    readonly property var metrics: Appearance.default.metrics
    readonly property var scheme: Appearance.default.schemes[Appearance.default.defaultScheme]
    readonly property var palette: highContrast ? Object.assign({}, scheme.palette, {
        text: Object.assign({}, scheme.palette.text, {
            secondaryLabel: scheme.highContrast.secondaryLabel,
            tertiaryLabel: scheme.highContrast.tertiaryLabel,
            placeholder: scheme.highContrast.tertiaryLabel
        })
    }) : scheme.palette
    readonly property var materials: highContrast ? Object.assign({}, scheme.materials, {
        menuBarTint: scheme.highContrast.menuBarTint,
        glassTintOpacity: scheme.highContrast.glassTintOpacity,
        unblurredPopupOpacity: scheme.highContrast.glassTintOpacity
    }) : scheme.materials
    readonly property string textFont: Appearance.default.fonts.text
    readonly property int menuBarBaseline: metrics.menuBarHeight - metrics.menuBarBaselineInset
    readonly property ShellPalette controls: ShellPalette { tokens: theme.palette }
}
