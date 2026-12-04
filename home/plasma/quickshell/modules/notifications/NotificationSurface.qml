import QtQuick
import qs.design

Rectangle {
    id: surface
    property bool emphasized

    radius: Theme.notificationCardRadius
    border.color: Theme.colors.notificationStroke
    gradient: Gradient {
        GradientStop { position: 0; color: surface.emphasized ? Theme.colors.notificationHoverTop : Theme.colors.notificationSurfaceTop }
        GradientStop { position: 1; color: surface.emphasized ? Theme.colors.notificationHoverBottom : Theme.colors.notificationSurfaceBottom }
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: -1
        z: -1
        radius: surface.radius + 1
        color: Theme.colors.notificationShadow
    }
}
