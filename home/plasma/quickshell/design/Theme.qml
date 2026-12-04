pragma Singleton
import QtQuick

QtObject {
    // Sequoia Dark panel material. KWin applies its configured blur behind the mask.
    readonly property color panelTint: Qt.rgba(40 / 255, 40 / 255, 40 / 255, 0.40)
    readonly property color panelStroke: "#1a1a1a"
    readonly property color separatorStroke: "#0d0d0d"
    readonly property color popupBackground: "#f22b2b30"
    readonly property color popupBorder: "#646467"
    readonly property int popupRadius: 14
    readonly property color selection: "#554f667f"
    readonly property color overlayBackground: "#ed242429"
    readonly property string displayFont: "SF Pro Display"
    readonly property string textFont: "SF Pro Text"
    readonly property color tooltipBackground: "#33333f"
    readonly property color tooltipInnerStroke: "#51515c"
    readonly property color tooltipOuterStroke: "black"
    readonly property color tooltipText: "#f5f5f5"
    readonly property color badgeBackground: "#ff3b30"
    readonly property color badgeText: "white"
}
