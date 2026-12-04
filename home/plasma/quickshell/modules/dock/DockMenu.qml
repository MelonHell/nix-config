import QtQuick.Controls as Controls
import qs.design

Controls.Menu {
    id: menu
    required property var dock
    palette: Theme.controls
    popupType: Controls.Popup.Window
    DockHold { dock: menu.dock; active: menu.visible }
}
