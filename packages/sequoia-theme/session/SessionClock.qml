import QtQuick
import QtQuick.Effects

Item {
    id: clock

    property Item backdrop
    property real screenHeight: parent ? parent.height : 720
    property date now: new Date()
    readonly property var locale: Qt.locale()
    readonly property bool frosted: backdrop !== null && GraphicsInfo.api !== GraphicsInfo.Software
    readonly property string dayPeriod: now.getHours() < 12 ? locale.amText : locale.pmText

    implicitWidth: glyphs.implicitWidth
    implicitHeight: glyphs.implicitHeight

    ShaderEffectSource {
        id: backdropSlice

        readonly property point origin: clock.frosted ? clock.parent.mapToItem(clock.backdrop, clock.x, clock.y) : Qt.point(0, 0)

        anchors.fill: parent
        sourceItem: clock.frosted ? clock.backdrop : null
        sourceRect: Qt.rect(origin.x, origin.y, width, height)
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: backdropSlice
        visible: clock.frosted
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 0.8
        blurMax: 24
        maskEnabled: true
        maskSource: glyphLayer
    }

    Column {
        id: glyphs

        anchors.fill: parent
        spacing: 4
        opacity: clock.frosted ? 1 : 0.66

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: clock.now.toLocaleDateString(clock.locale, clock.locale.name === "en_US" ? "dddd, MMMM d" : "dddd, d MMMM")
            color: "white"
            font.family: "SF Pro Text"
            font.weight: Font.DemiBold
            font.pixelSize: Math.round(Math.max(16, Math.min(67, clock.screenHeight * 0.035)))
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: clock.now.toLocaleTimeString(clock.locale, Locale.ShortFormat).replace(clock.dayPeriod, "").trim()
            color: "white"
            font.family: "SF Pro Rounded"
            font.weight: Font.Bold
            font.pixelSize: Math.round(Math.max(52, Math.min(216, clock.screenHeight * 0.118)))
        }
    }

    ShaderEffectSource {
        id: glyphLayer

        anchors.fill: parent
        sourceItem: clock.frosted ? glyphs : null
        hideSource: clock.frosted
        visible: clock.frosted
        opacity: 0.66
    }

    Timer {
        interval: 1000
        repeat: true
        running: clock.visible
        triggeredOnStart: true
        onTriggered: clock.now = new Date()
    }
}
