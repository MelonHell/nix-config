import QtQuick
import QtQuick.Shapes
import qs.design

Item {
    id: bubble
    required property string title
    required property real anchorX
    property string description
    property real maximumWidth: 320
    property bool arrowUp: false
    property bool wrapTitle: true

    readonly property real titleHeight: wrapTitle ? Math.max(28, label.implicitHeight + 10) : 28
    readonly property int arrowHeight: 8
    readonly property real bodyHeight: titleHeight + (description ? detail.implicitHeight + 2 : 0)
    readonly property int edgeMargin: 5
    readonly property real tailCenter: Math.max(16, Math.min(width - 16, anchorX - x))

    width: Math.min(Math.max(36, Math.ceil(Math.max(label.implicitWidth, detail.implicitWidth)) + 26),
        maximumWidth, Math.max(0, parent.width - 2 * edgeMargin))
    height: bodyHeight + arrowHeight
    x: Math.round(Math.max(edgeMargin, Math.min(parent.width - width - edgeMargin, anchorX - width / 2)))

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
            Q ${tail + 6.5} ${bottom} ${tail + 4.5} ${bodyHeight + 1} L ${tail + 1.5} ${bodyHeight + 5}
            Q ${tail} ${bodyHeight + 7.5} ${tail - 1.5} ${bodyHeight + 5} L ${tail - 4.5} ${bodyHeight + 1}
            Q ${tail - 6.5} ${bottom} ${tail - 9.5} ${bottom} H 5.5
            Q 1.5 ${bottom} 1.5 ${bottomCorner} V 5.5 Q 1.5 1.5 5.5 1.5 Z`
    }

    component Outline: ShapePath {
        joinStyle: ShapePath.RoundJoin
        PathSvg { path: bubble.outline }
    }

    Shape {
        anchors.fill: parent
        transform: Scale {
            origin.y: bubble.height / 2
            yScale: bubble.arrowUp ? -1 : 1
        }
        preferredRendererType: Shape.CurveRenderer
        Outline { strokeWidth: 3; strokeColor: Theme.palette.state.popupShadow; fillColor: "transparent" }
        Outline { strokeWidth: 1; strokeColor: Theme.palette.state.strongBorder; fillColor: Theme.palette.surface.popover }
    }

    Text {
        id: label
        anchors { left: parent.left; right: parent.right; margins: 13 }
        y: bubble.arrowUp ? bubble.arrowHeight : 0
        height: bubble.titleHeight
        text: bubble.title
        textFormat: Text.PlainText
        color: Theme.palette.text.label
        font.family: Theme.type.family
        font.pixelSize: Theme.type.title
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        wrapMode: bubble.wrapTitle ? Text.Wrap : Text.NoWrap
        maximumLineCount: bubble.wrapTitle ? 3 : 1
        elide: Text.ElideRight
    }

    Text {
        id: detail
        anchors { left: parent.left; right: parent.right; margins: 13 }
        y: label.y + label.height - 2
        visible: text.length > 0
        text: bubble.description
        textFormat: Text.PlainText
        color: Theme.palette.text.secondaryLabel
        font.family: Theme.type.family
        font.pixelSize: Theme.type.supporting
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        maximumLineCount: 3
        elide: Text.ElideRight
    }
}
