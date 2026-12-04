import QtQuick

DockTile {
    id: tile
    required property string artworkName
    icon: ""
    artwork: Component {
        Image {
            source: "file:///etc/xdg/sequoia-reference/" + tile.artworkName + ".png"
            smooth: true
            mipmap: true
        }
    }
}
