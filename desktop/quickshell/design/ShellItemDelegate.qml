import QtQuick
import QtQuick.Controls.Basic as Controls

// A list row lit by hover, press and keyboard focus; marked rows get a check in the left padding.
Controls.ItemDelegate {
    id: delegate
    property bool marked: false
    property string toolTip
    property int cornerRadius: Theme.metrics.controlRadius

    Controls.ToolTip.visible: hovered && toolTip.length > 0
    Controls.ToolTip.delay: Theme.delay.tooltip
    Controls.ToolTip.text: toolTip
    background: ControlBackground {
        radius: delegate.cornerRadius
        pressed: delegate.down
        hovered: delegate.hovered
        focused: delegate.visualFocus
        Text {
            width: delegate.leftPadding
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignHCenter
            text: delegate.marked ? "✓" : ""
            font: delegate.font
            color: Theme.palette.text.label
        }
    }
}
