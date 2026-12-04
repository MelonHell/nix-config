import QtQuick

Palette {
    required property var colors
    // Read the application's active QPA palette independently of Controls.
    readonly property SystemPalette systemColors: SystemPalette { colorGroup: SystemPalette.Active }

    window: colors.controls.window
    base: colors.controls.base
    button: colors.controls.button
    text: colors.controls.text
    windowText: colors.controls.text
    buttonText: colors.controls.text
    accent: systemColors.accent
    highlight: systemColors.highlight
    highlightedText: contrastingText(systemColors.highlight, systemColors.highlightedText)
    disabled.text: colors.controls.disabledText
    disabled.windowText: colors.controls.disabledText
    disabled.buttonText: colors.controls.disabledText

    function luminance(color: color): real {
        function linear(channel) {
            return channel <= 0.04045 ? channel / 12.92 : Math.pow((channel + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(color.r) + 0.7152 * linear(color.g) + 0.0722 * linear(color.b)
    }

    function contrastingText(background: color, preferred: color): color {
        const bg = luminance(background) + 0.05
        const fg = luminance(preferred) + 0.05
        if (Math.max(bg, fg) / Math.min(bg, fg) >= 4.5)
            return preferred
        // Respect the scheme's foreground whenever it has enough contrast for menu text.
        return bg / 0.05 >= 1.05 / bg ? "black" : "white"
    }
}
