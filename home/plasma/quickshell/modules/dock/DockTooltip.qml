import QtQuick
import QtQuick.Shapes
import qs.design

Item {
    id: bubble
    required property string title
    required property point iconPosition

    readonly property int gap: 14
    readonly property int bodyHeight: 28
    readonly property int edgeMargin: 5
    readonly property real tailCenter: Math.max(16, Math.min(width - 16, iconPosition.x - x))

    width: Math.min(Math.max(36, Math.ceil(label.implicitWidth) + 26), Math.max(0, parent.width - 2 * edgeMargin))
    height: bodyHeight + 8
    x: Math.round(Math.max(edgeMargin, Math.min(parent.width - width - edgeMargin, iconPosition.x - width / 2)))
    y: Math.round(iconPosition.y - height - gap)

    // Both strokes follow the same closed outline, including the rounded tip.
    readonly property string outline: {
        const right = width - 1.5
        const rightCorner = right - 4
        const bottom = bodyHeight - 1.5
        const bottomCorner = bottom - 4
        const tail = tailCenter
        return `M 5.5 1.5 H ${rightCorner}
            Q ${right} 1.5 ${right} 5.5 V ${bottomCorner}
            Q ${right} ${bottom} ${rightCorner} ${bottom} H ${tail + 9.5}
            Q ${tail + 6.5} ${bottom} ${tail + 4.5} 29 L ${tail + 1.5} 33
            Q ${tail} 35.5 ${tail - 1.5} 33 L ${tail - 4.5} 29
            Q ${tail - 6.5} ${bottom} ${tail - 9.5} ${bottom} H 5.5
            Q 1.5 ${bottom} 1.5 ${bottomCorner} V 5.5 Q 1.5 1.5 5.5 1.5 Z`
    }

    component Outline: ShapePath {
        joinStyle: ShapePath.RoundJoin
        PathSvg { path: bubble.outline }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        Outline { strokeWidth: 3; strokeColor: Theme.colors.tooltipOuterStroke; fillColor: Theme.colors.tooltipOuterStroke }
        Outline { strokeWidth: 1; strokeColor: Theme.colors.tooltipInnerStroke; fillColor: Theme.colors.tooltipBackground }
    }

    Text {
        id: label
        anchors { left: parent.left; right: parent.right; margins: 13 }
        height: bubble.bodyHeight
        text: bubble.title
        textFormat: Text.PlainText
        color: Theme.colors.tooltipText
        font.family: Theme.textFont
        font.pixelSize: 14
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
}
