import QtQuick
import Quickshell

Item {
    id: surface
    required property real windowY
    readonly property real cornerExtent: Math.max(0, Math.min(width / 2, height * 0.35))
    readonly property real exponent: 2.8
    readonly property int cornerRows: Math.ceil(cornerExtent)

    // Wayland blur regions use integer surface coordinates. Rasterize the same
    // contour at row centers so KWin only blurs pixels underneath the material.
    readonly property Region blurMask: Region {
        x: Math.round(surface.x)
        y: Math.round(surface.windowY) + surface.cornerRows
        width: Math.round(surface.width)
        height: Math.max(0, Math.round(surface.height) - 2 * surface.cornerRows)
    }
    Instantiator {
        model: surface.cornerRows
        onObjectAdded: (index, band) => surface.blurMask.regions.push(band)
        delegate: Region {
            id: band
            required property int index
            readonly property real t: Math.max(0, 1 - (index + 0.5) / surface.cornerExtent)
            readonly property int inset: Math.round(surface.cornerExtent *
                (1 - Math.pow(1 - Math.pow(t, surface.exponent), 1 / surface.exponent)))
            x: Math.round(surface.x) + inset
            y: Math.round(surface.windowY) + index
            width: Math.round(surface.width) - 2 * inset
            height: 1
            Region {
                x: band.x; width: band.width; height: 1
                y: Math.round(surface.windowY + surface.height) - band.index - 1
            }
        }
    }

    ShaderEffect {
        anchors.fill: parent
        anchors.margins: -1
        property vector2d shelfSize: Qt.vector2d(surface.width, surface.height)
        property real cornerExtent: surface.cornerExtent
        property real exponent: surface.exponent
        fragmentShader: Qt.resolvedUrl("DockSurface.frag.qsb")
    }
}
