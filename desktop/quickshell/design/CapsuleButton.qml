import QtQuick
import QtQuick.Controls.Basic as Controls
import qs.design

Controls.Button {
    id: button
    property bool round
    flat: true
    hoverEnabled: true
    horizontalPadding: round ? 0 : 11
    verticalPadding: 3
    implicitWidth: round ? implicitHeight : contentItem.implicitWidth + 2 * horizontalPadding
    implicitHeight: 24
    font.family: Theme.textFont
    font.pixelSize: round ? 15 : 11
    font.weight: Font.Medium
    contentItem: Text {
        text: button.text
        textFormat: Text.PlainText
        color: button.enabled ? Theme.palette.text.label : Theme.palette.text.tertiaryLabel
        font: button.font
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
    background: ControlBackground {
        radius: height / 2
        color: Theme.materials.floatingControlFill
        border.color: Theme.palette.state.border
        pressed: button.down
        hovered: button.hovered
        focused: button.visualFocus
    }
}
