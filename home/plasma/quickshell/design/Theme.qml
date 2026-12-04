pragma Singleton
import QtQuick
import qs.design.palettes
import qs.settings

QtObject {
    readonly property ShellPalette sequoiaDark: ShellPalette { colors: SequoiaDark }
    readonly property var palettes: ({ dark: sequoiaDark })
    readonly property list<string> schemes: Object.keys(palettes)
    readonly property ShellPalette controls: schemes.includes(ShellPreferences.colorScheme)
        ? palettes[ShellPreferences.colorScheme] : sequoiaDark
    readonly property QtObject colors: controls.colors

    readonly property int menuBarHeight: 24
    readonly property int menuBarBaseline: menuBarHeight - 8
    readonly property int menuBarPopupGap: 1
    readonly property int popupRadius: 14
    readonly property string displayFont: "SF Pro Display"
    readonly property string textFont: "SF Pro Text"
}
