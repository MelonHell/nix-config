import QtQuick
import QtQuick.Effects

Item {
    id: clock

    property Item backdrop
    readonly property real screenHeight: parent ? parent.height : 720
    property date now: new Date()
    readonly property var locale: Qt.locale()
    readonly property bool frosted: backdrop !== null && GraphicsInfo.api !== GraphicsInfo.Software

    anchors.horizontalCenter: parent.horizontalCenter
    y: Math.round(screenHeight * 0.09)
    implicitWidth: Math.max(dateLabel.implicitWidth, timeLabel.implicitWidth)
    implicitHeight: timeLabel.y + timeLabel.implicitHeight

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
        blurMax: Math.round(Math.max(12, Math.min(64, clock.screenHeight * 0.028)))
        maskEnabled: true
        maskSource: glyphLayer
    }

    Item {
        id: glyphs

        anchors.fill: parent
        opacity: clock.frosted ? 1 : SessionStyle.colors.clockOpacity

        Text {
            id: dateLabel

            anchors.horizontalCenter: parent.horizontalCenter
            text: clock.now.toLocaleDateString(clock.locale, "dddd, d MMMM")
            color: SessionStyle.colors.foreground
            font.family: SessionStyle.fonts.display
            font.weight: Font.DemiBold
            font.pixelSize: Math.round(Math.max(16, clock.screenHeight * 0.0286))
        }

        Text {
            id: timeLabel

            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(clock.screenHeight * 0.025)
            text: clock.now.toLocaleTimeString(clock.locale, "hh:mm")
            color: SessionStyle.colors.foreground
            font.family: SessionStyle.fonts.rounded
            font.weight: Font.Medium
            font.pixelSize: Math.round(Math.max(52, clock.screenHeight * 0.118))
            font.letterSpacing: -0.75
        }
    }

    ShaderEffectSource {
        id: glyphLayer

        anchors.fill: parent
        sourceItem: clock.frosted ? glyphs : null
        hideSource: clock.frosted
        visible: clock.frosted
        opacity: SessionStyle.colors.clockOpacity
    }

    Timer {
        interval: 1000
        repeat: true
        running: clock.visible
        triggeredOnStart: true
        onTriggered: clock.now = new Date()
    }
}
