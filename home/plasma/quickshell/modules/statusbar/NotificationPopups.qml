import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.design

PanelWindow {
    screen: Quickshell.screens[0]
    anchors { top: true; right: true }
    margins { top: Theme.menuBarHeight + 6; right: 8 }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "new-ui-notifications"
    color: "transparent"
    visible: !SystemStatus.quiet && cards.count > 0
    implicitWidth: 302
    implicitHeight: Math.max(1, cards.implicitHeight)
    NotificationCards { id: cards; width: parent.width; feed: SystemStatus.popups; isPopup: true }
}
