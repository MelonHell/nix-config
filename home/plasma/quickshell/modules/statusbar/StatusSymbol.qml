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
    readonly property var paths: ({
        search: "M 11,10.8 L 15,14.8 M 12,6.8 A 5.2,5.2 0 1 1 1.6,6.8 A 5.2,5.2 0 1 1 12,6.8",
        controls: "M 4.2,2.6 H 11.8 A 2.15,2.15 0 1 1 11.8,6.9 H 4.2 A 2.15,2.15 0 1 1 4.2,2.6 Z M 4.2,9.1 H 11.8 A 2.15,2.15 0 1 1 11.8,13.4 H 4.2 A 2.15,2.15 0 1 1 4.2,9.1 Z M 4.5,4.75 h 0.2 M 11.5,11.25 h 0.2",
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
