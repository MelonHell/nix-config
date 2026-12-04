import QtQuick.Controls as Controls

Controls.Menu {
    id: menu
    required property var dock
    popupType: Controls.Popup.Window
    DockHold { dock: menu.dock; active: menu.visible }
}
