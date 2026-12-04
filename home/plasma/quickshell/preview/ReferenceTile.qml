import QtQuick
import qs.design
import qs.modules.dock
import org.kde.kirigami as Kirigami

DockTile {
    id: tile
    required property string artworkName
    readonly property string assets: "file:///etc/xdg/sequoia-reference/"
    icon: ""
    artwork: {
        switch (artworkName) {
        case "calendar": return calendar
        case "downloads": return downloads
        case "trash": return trash
        default: return appIcon
        }
    }

    component AppImage: Image {
        source: tile.assets + tile.artworkName + ".png"
        smooth: true
    }
    Component { id: appIcon; AppImage {} }

    Component {
        id: calendar
        AppImage {
            // The archive was captured on September 10.
            Rectangle {
                anchors.centerIn: parent
                width: parent.width * 0.88; height: width
                radius: width * 0.23
                color: "#f7f7f7"
                Rectangle {
                    anchors { left: parent.left; right: parent.right; top: parent.top }
                    height: parent.height * 0.31
                    topLeftRadius: parent.radius; topRightRadius: parent.radius
                    color: "#ed524c"
                    Text {
                        anchors.centerIn: parent
                        anchors.horizontalCenterOffset: parent.width * 0.024
                        text: "SEP"
                        color: "white"
                        font.family: Theme.displayFont
                        font.pixelSize: Math.round(parent.height * 0.68)
                        font.weight: Font.DemiBold
                    }
                }
                Text {
                    x: -parent.width * 0.015
                    y: parent.height * 0.26
                    width: parent.width
                    height: parent.height * 0.72
                    text: "10"
                    color: "#171717"
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    font.family: Theme.displayFont
                    font.pixelSize: Math.round(parent.height * 0.625)
                    font.weight: Font.Light
                }
            }
        }
    }
    Component {
        id: downloads
        Item {
            Item {
                anchors.centerIn: parent; width: parent.width * 0.9; height: width
                Repeater {
                    model: 3
                    Rectangle {
                        required property int index
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: -5 + index * 3
                        width: parent.width - 10 + index * 5; height: width
                        color: "#f6f4ef"; border.color: "#767571"
                        Image { anchors.fill: parent; anchors.margins: 2; source: tile.assets + "download.png" }
                    }
                }
            }
        }
    }
    Component {
        id: trash
        Item {
            Kirigami.Icon {
                anchors.centerIn: parent
                width: parent.width * 1.18; height: width
                roundToIconSize: false
                source: "user-trash-full"
            }
        }
    }
}
