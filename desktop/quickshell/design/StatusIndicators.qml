import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import QtQuick.Shapes

RowLayout {
    id: status

    property string layoutLabel
    property string layoutDescription
    property string layoutAccessibleName: layoutLabel.length > 0
        ? qsTr("Keyboard layout: %1").arg(layoutDescription || layoutLabel) : layoutDescription
    property bool layoutVisible: layoutLabel.length > 0
    property int batteryPercent: -1
    property string batteryAccessibleName: qsTr("Battery at %1%").arg(batteryPercent)
    property string networkKind
    property string networkLabel
    property int networkLevel: -1
    property bool powerVisible: false
    property string powerLabel: qsTr("Power")
    required property color foreground
    required property color highlight
    required property string textFont
    required property var metrics
    required property int buttonHeight
    property int buttonPadding: 0
    property bool highlightOnHover: true
    property bool layoutSelected: false
    property bool batterySelected: false
    property bool networkSelected: false
    property bool layoutInteractive: true
    property bool batteryInteractive: true
    property bool networkInteractive: true
    readonly property alias networkButton: network

    signal layoutRequested(Item button)
    signal batteryRequested(Item button)
    signal networkRequested(Item button)
    signal powerRequested(Item button)

    component Indicator: Controls.ToolButton {
        id: indicator

        property bool selected

        Layout.preferredHeight: status.buttonHeight
        hoverEnabled: true
        horizontalPadding: status.buttonPadding
        verticalPadding: 0
        Accessible.name: text

        background: Rectangle {
            radius: status.metrics.controlRadius
            color: indicator.selected || indicator.visualFocus || (status.highlightOnHover && indicator.hovered)
                ? status.highlight : "transparent"
        }
        Keys.onReturnPressed: clicked()
        Keys.onEnterPressed: clicked()
    }

    component Caption: Text {
        textFormat: Text.PlainText
        font.family: status.textFont
        font.pixelSize: status.metrics.type.body
        font.weight: Font.Medium
        color: status.foreground
    }

    Indicator {
        id: keyboard

        visible: status.layoutVisible
        enabled: status.layoutInteractive
        text: status.layoutAccessibleName
        selected: status.layoutSelected
        onClicked: status.layoutRequested(keyboard)

        contentItem: RowLayout {
            spacing: 6

            Caption { visible: text.length > 0; text: status.layoutLabel }

            Shape {
                Layout.preferredWidth: 16
                Layout.preferredHeight: 10

                ShapePath {
                    strokeColor: status.foreground
                    strokeWidth: 1
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    PathSvg {
                        path: "M1.75 0.75 H14.25 Q15.25 0.75 15.25 1.75 V8.25 Q15.25 9.25 14.25 9.25 H1.75 Q0.75 9.25 0.75 8.25 V1.75 Q0.75 0.75 1.75 0.75 Z M3.5 3 h0.6 m2.5 0 h0.6 m2.5 0 h0.6 m2.5 0 h0.6 M3.5 5 h0.6 m2.5 0 h0.6 m2.5 0 h0.6 m2.5 0 h0.6 M5 7 h6"
                    }
                }
            }
        }
    }

    Indicator {
        id: battery

        visible: status.batteryPercent >= 0
        enabled: status.batteryInteractive
        text: status.batteryAccessibleName
        selected: status.batterySelected
        onClicked: status.batteryRequested(battery)

        contentItem: RowLayout {
            spacing: 5

            Caption { text: qsTr("%1 %").arg(status.batteryPercent) }

            Item {
                Layout.preferredWidth: 25
                Layout.preferredHeight: 12

                Rectangle {
                    width: 22
                    height: 12
                    radius: 2.5
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.alpha(status.foreground, status.metrics.statusIndicators.batteryOutlineOpacity)

                    Rectangle {
                        x: 2
                        y: 2
                        width: (parent.width - 4) * Math.max(0, Math.min(100, status.batteryPercent)) / 100
                        height: parent.height - 4
                        radius: 1
                        color: status.foreground
                    }
                }

                Rectangle {
                    x: 23
                    y: 4
                    width: 2
                    height: 4
                    radius: 1
                    color: Qt.alpha(status.foreground, status.metrics.statusIndicators.batteryOutlineOpacity)
                }
            }
        }
    }

    Indicator {
        id: network

        visible: status.networkKind.length > 0
        enabled: status.networkInteractive
        text: status.networkLabel
        selected: status.networkSelected
        onClicked: status.networkRequested(network)

        contentItem: Item {
            implicitWidth: 16
            implicitHeight: 16

            Shape {
                anchors.centerIn: parent
                width: 16
                height: 12
                visible: status.networkKind === "wifi"

                component Arc: ShapePath {
                    required property int threshold
                    strokeColor: status.networkLevel === -1 || status.networkLevel >= threshold
                        ? status.foreground : Qt.alpha(status.foreground, status.metrics.statusIndicators.networkInactiveOpacity)
                    strokeWidth: 1.5
                    capStyle: ShapePath.RoundCap
                    fillColor: "transparent"
                }

                Arc { threshold: 4; PathSvg { path: "M0.9 4.1 Q8 -2.2 15.1 4.1" } }
                Arc { threshold: 3; PathSvg { path: "M3.5 6.5 Q8 2.5 12.5 6.5" } }
                Arc { threshold: 2; PathSvg { path: "M5.9 8.8 Q8 7 10.1 8.8" } }
                Arc { threshold: 1; PathSvg { path: "M7.9 11 h0.2" } }
            }

            Shape {
                anchors.centerIn: parent
                width: 16
                height: 16
                visible: status.networkKind !== "wifi"

                ShapePath {
                    strokeColor: status.foreground
                    strokeWidth: 1.5
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    fillColor: "transparent"
                    PathSvg {
                        path: status.networkKind === "wired" ? "M 2,2.5 H 14 V 10 H 2 Z M 8,10 V 13 M 5,13 H 11"
                            : "M 1.2,5 Q 5,1.8 9,2.8 M 4,8 Q 5.5,6.7 6.8,6.5 M 7.9,13 h 0.1 M 2,1.5 L 14,14"
                    }
                }
            }
        }
    }

    Indicator {
        id: power

        visible: status.powerVisible
        text: status.powerLabel
        onClicked: status.powerRequested(power)

        contentItem: Item {
            implicitWidth: 16
            implicitHeight: 16

            Shape {
                anchors.centerIn: parent
                width: 16
                height: 16

                ShapePath {
                    strokeColor: status.foreground
                    strokeWidth: 1.5
                    capStyle: ShapePath.RoundCap
                    fillColor: "transparent"
                    PathSvg { path: "M 8,1.1 V 7 M 4.1,3.9 A 5.8,5.8 0 1 0 11.9,3.9" }
                }
            }
        }
    }
}
