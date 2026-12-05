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
        color: button.enabled ? Theme.colors.controls.text : Theme.colors.controls.disabledText
        font: button.font
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
    background: Rectangle {
        radius: height / 2
        color: button.down ? Theme.colors.menuEdge : button.hovered ? Theme.colors.controlHighlight : Theme.colors.notificationButton
        border.color: button.visualFocus ? Theme.controls.highlight : Theme.colors.notificationButtonEdge
    }
}
