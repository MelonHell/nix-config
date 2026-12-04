pragma Singleton
import QtQuick
import "palettes/SequoiaDark.mjs" as SequoiaDark
import "../settings"

QtObject {
    readonly property ShellPalette sequoiaDark: ShellPalette { colors: SequoiaDark.default }
    readonly property var palettes: ({ dark: sequoiaDark })
    readonly property list<string> schemes: Object.keys(palettes)
    readonly property ShellPalette controls: schemes.includes(ShellPreferences.colorScheme)
        ? palettes[ShellPreferences.colorScheme] : sequoiaDark
    readonly property var colors: controls.colors

    readonly property int menuBarHeight: 24
    readonly property int menuBarBaseline: menuBarHeight - 8
    readonly property int menuBarPopupGap: 1
    readonly property int popupRadius: 14
    readonly property int notificationCardWidth: 346
    readonly property int notificationCardRadius: 16
    readonly property int notificationSideInset: 6
    readonly property string textFont: "SF Pro Text"
}
