import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Wayland
import org.kde.kirigami as Kirigami
import qs.design
import qs.services
import qs.i18n

PanelWindow {
    id: launcher
    required property TaskService taskService
    visible: false
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "new-ui-applications"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    contentItem.palette: Theme.controls
    color: Theme.colors.overlayBackground
    onVisibleChanged: if (visible) { search.clear(); grid.currentIndex = 0; search.forceActiveFocus() }

    function openEntry(entry) {
        if (entry) { visible = false; entry.execute() }
    }
    Shortcut { sequence: "Escape"; enabled: launcher.visible; onActivated: launcher.visible = false }
    MouseArea { anchors.fill: parent; onClicked: launcher.visible = false }
    Column {
        anchors.centerIn: parent
        spacing: 28
        Controls.TextField {
            id: search
            width: Math.min(320, grid.width)
            anchors.horizontalCenter: parent.horizontalCenter
            placeholderText: I18n.strings.searchApplications
            onAccepted: launcher.openEntry(grid.currentItem?.modelData)
            onTextChanged: grid.currentIndex = 0
            Keys.onDownPressed: { grid.forceActiveFocus(); grid.currentIndex = 0 }
        }
        GridView {
            id: grid
            width: Math.max(120, Math.floor(Math.min(1000, launcher.width - 40) / 120) * 120)
            height: Math.min(launcher.height * 0.64, Math.max(cellHeight, Math.ceil(count / (width / cellWidth)) * cellHeight))
            cellWidth: 120; cellHeight: 106
            clip: true
            model: ScriptModel {
                values: {
                    if (!launcher.visible) return []
                    const query = search.text.trim().toLocaleLowerCase()
                    return DesktopEntries.applications.values.filter(app => !app.noDisplay &&
                        [app.name, app.genericName, app.id, ...app.keywords].join(" ").toLocaleLowerCase().includes(query))
                        .sort((a, b) => a.name.localeCompare(b.name))
                }
            }
            keyNavigationEnabled: true
            Keys.onReturnPressed: launcher.openEntry(currentItem?.modelData)
            Controls.ScrollBar.vertical: Controls.ScrollBar {}
            Controls.Label { anchors.centerIn: parent; visible: grid.count === 0; text: I18n.strings.noResults }
            delegate: Controls.ItemDelegate {
                id: app
                required property var modelData
                width: grid.cellWidth; height: grid.cellHeight
                highlighted: grid.activeFocus && GridView.isCurrentItem
                background: SelectionBackground { radius: 12; highlighted: app.hovered || app.highlighted }
                onClicked: launcher.openEntry(modelData)
                contentItem: Column {
                    spacing: 6
                    Kirigami.Icon {
                        width: 60; height: 60; anchors.horizontalCenter: parent.horizontalCenter
                        source: app.modelData.icon || "application-x-executable"
                    }
                    Controls.Label { width: parent.width; text: app.modelData.name; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight }
                }
                TapHandler {
                    acceptedButtons: Qt.RightButton
                    onTapped: pin.popup()
                }
                Controls.Menu {
                    id: pin
                    popupType: Controls.Popup.Window
                    readonly property string pinnedUrl: launcher.taskService.launcherFor(app.modelData.id)
                    Controls.MenuItem {
                        text: pin.pinnedUrl !== "" ? I18n.strings.unpin : I18n.strings.pin
                        onTriggered: {
                            if (pin.pinnedUrl !== "")
                                launcher.taskService.tasks.requestRemoveLauncher(pin.pinnedUrl)
                            else launcher.taskService.pin(app.modelData.id)
                        }
                    }
                }
            }
        }
    }
}
