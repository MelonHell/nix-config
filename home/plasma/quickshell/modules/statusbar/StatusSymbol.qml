import QtQuick
import QtQuick.Shapes
import qs.design

// Sixteen-point monochrome glyphs keep their weight independent of the desktop icon theme.
Shape {
    id: glyph
    required property string symbol
    width: 16
    height: 16
    preferredRendererType: Shape.CurveRenderer
    readonly property string speaker: "M 1.5,6 H 4 L 7.3,3 V 13 L 4,10 H 1.5 Z"
    readonly property string innerWave: " M 9.4,6.5 Q 10.8,8 9.4,9.5"
    readonly property string middleWave: " M 11.3,4.8 Q 14.2,8 11.3,11.2"
    readonly property string microphone: "M 6,4 A 2,2 0 0 1 10,4 V 7 A 2,2 0 0 1 6,7 Z M 4,7 A 4,4 0 0 0 12,7 M 8,11 V 14 M 6,14 H 10"
    readonly property var paths: ({
        search: "M 11,10.8 L 15,14.8 M 12,6.8 A 5.2,5.2 0 1 1 1.6,6.8 A 5.2,5.2 0 1 1 12,6.8",
        controls: "M 4.2,2.6 H 11.8 A 2.15,2.15 0 1 1 11.8,6.9 H 4.2 A 2.15,2.15 0 1 1 4.2,2.6 Z M 4.2,9.1 H 11.8 A 2.15,2.15 0 1 1 11.8,13.4 H 4.2 A 2.15,2.15 0 1 1 4.2,9.1 Z M 4.5,4.75 h 0.2 M 11.5,11.25 h 0.2",
        keyboard: "M 2.5,3.5 H 13.5 Q 14.5,3.5 14.5,4.5 V 11.5 Q 14.5,12.5 13.5,12.5 H 2.5 Q 1.5,12.5 1.5,11.5 V 4.5 Q 1.5,3.5 2.5,3.5 Z M 4.5,6.5 h 0.05 M 8,6.5 h 0.05 M 11.5,6.5 h 0.05 M 4.5,9.5 H 11.5",
        fileOperations: "M 14.5,8 A 6.5,6.5 0 1 1 1.5,8 A 6.5,6.5 0 1 1 14.5,8 M 8,4.7 V 11.2 M 5.4,8.6 L 8,11.2 L 10.6,8.6",
        trayOverflow: "M 3,6 L 8,11 L 13,6",
        volumeZero: glyph.speaker,
        volumeLow: glyph.speaker + glyph.innerWave,
        volumeMedium: glyph.speaker + glyph.innerWave + glyph.middleWave,
        volumeHigh: glyph.speaker + glyph.innerWave + glyph.middleWave + " M 13.1,3.1 Q 17.35,8 13.1,12.9",
        volumeMuted: glyph.speaker + " M 10.4,6 L 14.4,10 M 14.4,6 L 10.4,10",
        microphone: glyph.microphone,
        microphoneMuted: glyph.microphone + " M 2,2 L 14,14",
        camera: "M 2,4.5 H 9 A 1,1 0 0 1 10,5.5 V 10.5 A 1,1 0 0 1 9,11.5 H 2 A 1,1 0 0 1 1,10.5 V 5.5 A 1,1 0 0 1 2,4.5 Z M 10,7 L 14.5,4.5 V 11.5 L 10,9",
        screenCapture: "M 2.5,3 H 13.5 A 1,1 0 0 1 14.5,4 V 10 A 1,1 0 0 1 13.5,11 H 2.5 A 1,1 0 0 1 1.5,10 V 4 A 1,1 0 0 1 2.5,3 Z M 8,11 V 14 M 5.4,14 H 10.6 M 6.4,7 H 9.6",
        wifi: "M 1,5 Q 8,-0.8 15,5 M 3.6,8 Q 8,4.2 12.4,8 M 6.1,10.9 Q 8,9.2 9.9,10.9 M 8,13 h 0.05",
        wired: "M 2,2.5 H 14 V 10 H 2 Z M 8,10 V 13 M 5,13 H 11",
        offline: "M 1.2,5 Q 5,1.8 9,2.8 M 4,8 Q 5.5,6.7 6.8,6.5 M 7.9,13 h 0.1 M 2,1.5 L 14,14",
        battery: "M 2,4 H 12.5 Q 14,4 14,5.5 V 10.5 Q 14,12 12.5,12 H 2 Q 1,12 1,10.5 V 5.5 Q 1,4 2,4 Z M 15.5,7 V 9"
    })
    ShapePath {
        strokeColor: Theme.colors.barText
        strokeWidth: 1.5
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        fillColor: "transparent"
        PathSvg { path: glyph.paths[glyph.symbol] || "" }
    }
}
