import QtQuick

ShaderEffect {
    required property real shelfHeight
    width: 1
    // The 22 × 64 master is stretched vertically to the height of the plate.
    height: shelfHeight * 45 / 64
    property real lineHeight: height
    fragmentShader: Qt.resolvedUrl("DockSeparator.frag.qsb")
}
