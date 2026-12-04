import QtQuick
import org.kde.kirigami as Kirigami

DockTile {
    id: tile
    required property string artworkName
    property url assets: "file:///etc/xdg/sequoia-reference/"
    icon: ""
    artwork: Component {
        Item {
            Image {
                anchors.fill: parent
                visible: tile.artworkName !== "downloads" && tile.artworkName !== "trash"
                source: visible ? tile.assets + tile.artworkName + ".png" : ""
                smooth: true
            }
            // The archive was captured on September 10. Apple's guide uses July 17.
            Rectangle {
                visible: tile.artworkName === "calendar"
                anchors.centerIn: parent
                width: parent.width * 0.88; height: width
                radius: width * 0.23
                color: "#f7f7f7"
                Rectangle {
                    anchors { left: parent.left; right: parent.right; top: parent.top }
                    height: parent.height * 0.31
                    topLeftRadius: parent.radius; topRightRadius: parent.radius
                    color: "#ed524c"
                    Text { anchors.centerIn: parent; text: "SEP"; font.pixelSize: parent.height * 0.74; font.bold: true; color: "white" }
                }
                Text {
                    y: parent.height * 0.27; width: parent.width; height: parent.height * 0.72
                    text: "10"; color: "#171717"; horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter; font.pixelSize: parent.height * 0.66
                    font.weight: Font.Light
                }
            }
            Item {
                visible: tile.artworkName === "downloads"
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
            Kirigami.Icon {
                anchors.centerIn: parent
                width: parent.width * 1.18; height: width
                roundToIconSize: false
                visible: tile.artworkName === "trash"
                source: visible ? "user-trash-full" : ""
            }
        }
    }
}
