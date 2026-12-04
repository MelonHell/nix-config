import QtQuick

Palette {
    required property QtObject colors
    window: colors.controls.window
    base: colors.controls.base
    button: colors.controls.button
    text: colors.controls.text
    windowText: colors.controls.text
    buttonText: colors.controls.text
    highlight: colors.controls.highlight
    highlightedText: colors.controls.highlightedText
    disabled.text: colors.controls.disabledText
    disabled.windowText: colors.controls.disabledText
    disabled.buttonText: colors.controls.disabledText
}
