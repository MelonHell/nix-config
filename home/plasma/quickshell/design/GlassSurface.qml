import QtQuick
import Quickshell

Item {
    id: surface
    required property point windowOrigin

    // Top-left quarter of the fill and inside stroke in Figma instance 0:61.
    // Figma exports three cubics for radius 16 with 60% corner smoothing.
    readonly property string outerCorner: "M0 25.6 C0 16.63916 0 12.15874 1.743896 8.736152 "
        + "C3.27787 5.725559 5.725559 3.27787 8.736152 1.743896 C12.15874 0 16.63916 0 25.6 0"
    readonly property string innerCorner: "M1 25.6 C1 21.103079 1.000778 17.790529 1.214666 15.172663 "
        + "C1.4276 12.56647 1.846755 10.736968 2.634902 9.190143 "
        + "C4.073003 6.367711 6.367711 4.073003 9.190143 2.634902 "
        + "C10.736968 1.846755 12.566471 1.4276 15.172664 1.214666 "
        + "C17.790531 1.000778 21.103081 1 25.6 1"
    readonly property real cornerScale: Math.max(0, Math.min(1, width / 51.2, height / 51.2))
    readonly property int cornerRows: Math.ceil(25.6 * cornerScale)
    Path { id: contour; PathSvg { path: surface.outerCorner } }

    function insetAt(y: real): int {
        let low = 0, high = 1
        for (let i = 0; i < 14; ++i) {
            const mid = (low + high) / 2
            if (contour.pointAtPercent(mid).y * cornerScale > y) low = mid
            else high = mid
        }
        return Math.round(contour.pointAtPercent((low + high) / 2).x * cornerScale)
    }

    readonly property Region blurRegion: Region {
        x: Math.round(surface.windowOrigin.x)
        y: Math.round(surface.windowOrigin.y) + surface.cornerRows
        width: Math.round(surface.width)
        height: Math.max(0, Math.round(surface.height) - 2 * surface.cornerRows)
    }
    Instantiator {
        model: surface.cornerRows
        onObjectAdded: (index, band) => surface.blurRegion.regions.push(band)
        delegate: Region {
            id: band
            required property int index
            readonly property int inset: surface.insetAt(index + 0.5)
            x: Math.round(surface.windowOrigin.x) + inset
            y: Math.round(surface.windowOrigin.y) + index
            width: Math.round(surface.width) - 2 * inset
            height: 1
            Region {
                x: band.x; width: band.width; height: 1
                y: Math.round(surface.windowOrigin.y + surface.height) - band.index - 1
            }
        }
    }

    Image {
        id: coverage
        visible: false
        // Alpha covers the whole plate. Red covers only its inside stroke.
        source: "data:image/svg+xml," + encodeURIComponent(
            '<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 32 32">'
            + '<path fill="white" d="' + surface.outerCorner + ' H32 V32 H0 Z"/>'
            + '<path fill="black" d="' + surface.innerCorner + ' H32 V32 H1 Z"/></svg>')
        sourceSize: Qt.size(Math.ceil(32 * Screen.devicePixelRatio), Math.ceil(32 * Screen.devicePixelRatio))
        smooth: true
    }
    ShaderEffect {
        anchors.fill: parent
        property var cornerMask: coverage
        property color tint: Theme.colors.panelTint
        property color stroke: Theme.colors.panelStroke
        property real strokeAlpha: Theme.scheme.additiveGlassStroke ? 0 : stroke.a
        property vector2d surfaceSize: Qt.vector2d(surface.width, surface.height)
        property real cornerScale: surface.cornerScale
        fragmentShader: Qt.resolvedUrl("GlassSurface.frag.qsb")
    }
}
