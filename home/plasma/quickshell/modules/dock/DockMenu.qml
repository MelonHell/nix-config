import qs.design

ShellMenu {
    id: menu
    required property var dock
    DockHold { dock: menu.dock; active: menu.visible }
}
