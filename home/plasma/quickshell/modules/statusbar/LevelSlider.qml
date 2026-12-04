import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import qs.design

ColumnLayout {
    id: level
    property alias title: caption.text
    property alias value: slider.value
    property alias maximum: slider.to
    signal moved(real value)
    spacing: 3
    Text {
        id: caption
        font.family: Theme.textFont
        font.pixelSize: 13
        font.weight: Font.DemiBold
        color: Theme.colors.controls.text
    }
    Controls.Slider {
        id: slider
        Layout.fillWidth: true
        implicitHeight: 21
        horizontalPadding: 0
        Accessible.name: level.title
        onMoved: level.moved(value)
        handle: null
        background: Rectangle {
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
            height: 17
            radius: height / 2
            color: Theme.colors.sliderTrack
            border.color: slider.visualFocus ? Theme.colors.menuHighlight : "transparent"
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(parent.height, slider.visualPosition * parent.width)
                height: parent.height
                radius: height / 2
                color: Theme.colors.sliderFill
            }
        }
    }
}
