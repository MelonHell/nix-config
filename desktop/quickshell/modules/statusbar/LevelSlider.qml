import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import qs.design

ColumnLayout {
    id: level
    property alias title: caption.text
    property alias value: slider.value
    property alias maximum: slider.to
    property alias stepSize: slider.stepSize
    property string accessibleName: title
    signal moved(real value)
    spacing: 3
    Text {
        id: caption
        Layout.fillWidth: true
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.family: Theme.textFont
        font.pixelSize: Theme.metrics.type.body
        font.weight: Font.DemiBold
        color: level.enabled ? Theme.colors.controls.text : Theme.colors.controls.disabledText
    }
    Controls.Slider {
        id: slider
        Layout.fillWidth: true
        implicitHeight: 21
        horizontalPadding: 0
        Accessible.name: level.accessibleName
        onMoved: level.moved(value)
        handle: null
        background: Rectangle {
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
            height: 17
            radius: height / 2
            color: Theme.colors.sliderTrack
            opacity: slider.enabled ? 1 : 0.5
            border.color: slider.visualFocus ? Theme.controls.highlight : "transparent"
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: slider.visualPosition * parent.width
                height: parent.height
                radius: Math.min(width, height) / 2
                color: Theme.colors.sliderFill
            }
        }
    }
}
