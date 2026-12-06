import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import Quickshell
import org.kde.notificationmanager as KDE
import qs.design
import qs.i18n
import qs.services

Controls.Popup {
    id: center
    required property ShellScreen targetScreen
    readonly property var feed: NotificationService.history
    readonly property bool hasHistory: history.count > 0
    // The list's content height is an estimate that shifts while scrolling; the window keeps its size until the scroll stops.
    property real fitContentHeight: 0
    readonly property real heightLimit: Math.max(1, (targetScreen?.height ?? 720) - Theme.metrics.menuBarHeight - 80)

    popupType: Controls.Popup.Window
    closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutsideParent
    focus: true
    padding: 0
    margins: 4
    width: Math.max(1, Math.min(Theme.metrics.notificationCardWidth + 2 * Theme.metrics.notificationSideInset,
        (targetScreen?.width ?? 370) - 2 * margins))
    height: Math.min(heightLimit, hasHistory ? Math.max(75, fitContentHeight) + 35 : 76)
    x: parent.width - width
    y: parent.height + Theme.metrics.menuBarPopupGap + 6
    background: Item {}

    onAboutToShow: NotificationService.activeCenter = center
    onAboutToHide: releaseCenter()
    onTargetScreenChanged: if (!targetScreen) close()
    Component.onDestruction: {
        releaseCenter()
        PopupFocus.close(center)
    }

    Connections {
        target: center
        function onVisibleChanged() {
            if (center.visible) PopupFocus.open(center)
            else PopupFocus.close(center)
        }
    }

    Binding {
        target: center
        property: "fitContentHeight"
        value: history.contentHeight
        when: !history.moving
        restoreMode: Binding.RestoreNone
    }

    function releaseCenter() {
        if (NotificationService.activeCenter === center) NotificationService.activeCenter = null
    }

    Connections {
        target: NotificationService
        function onActiveCenterChanged() {
            if (center.visible && NotificationService.activeCenter !== center) center.close()
        }
    }

    function setGroupExpanded(row: int, expanded: bool) {
        const index = feed.index(row, 0)
        if (!index.valid) return
        const group = feed.makePersistentModelIndex(feed.groupIndex(index))
        if (feed.setData(index, expanded, KDE.Notifications.IsGroupExpandedRole) && group.valid)
            history.positionViewAtIndex(group.row, ListView.Contain)
    }

    contentItem: FocusScope {
        ListView {
            id: history
            anchors { left: parent.left; right: parent.right; top: parent.top; bottom: clearAll.top; bottomMargin: 3 }
            visible: center.hasHistory
            model: center.visible ? center.feed : null
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            keyNavigationEnabled: false
            cacheBuffer: 360
            Controls.ScrollBar.vertical: Controls.ScrollBar {
                width: 4
                policy: Controls.ScrollBar.AsNeeded
            }
            delegate: Item {
                id: historyRow
                required property int index
                required property var model
                readonly property bool group: !!model?.isGroup
                readonly property bool expanded: !!model?.isGroupExpanded
                readonly property int stackCount: !group && model?.isInGroup && !expanded ? model.groupChildrenCount : 1

                width: ListView.view.width
                height: group && !expanded ? 0 : cell.height + 7

                Loader {
                    id: cell
                    x: Theme.metrics.notificationSideInset
                    y: 4
                    width: Math.max(1, historyRow.width - 2 * x)
                    active: !historyRow.group || historyRow.expanded
                    sourceComponent: historyRow.group ? groupHeader : notification
                }

                Component {
                    id: groupHeader
                    RowLayout {
                        spacing: 6
                        height: implicitHeight
                        Text {
                            Layout.fillWidth: true
                            text: historyRow.model?.applicationName || historyRow.model?.desktopEntry || I18n.strings.unknownNotificationSource
                            textFormat: Text.PlainText
                            font.family: Theme.textFont
                            font.pixelSize: 16
                            font.weight: Font.Bold
                            color: Theme.palette.text.label
                            elide: Text.ElideRight
                        }
                        CapsuleButton {
                            text: I18n.strings.showLess
                            onClicked: center.setGroupExpanded(historyRow.index, false)
                        }
                        CapsuleButton {
                            round: true
                            text: "×"
                            enabled: !!historyRow.model?.closable
                            Accessible.name: I18n.strings.clearNotificationGroup
                            Controls.ToolTip.visible: hovered
                            Controls.ToolTip.delay: 500
                            Controls.ToolTip.text: Accessible.name
                            onClicked: center.feed.close(center.feed.index(historyRow.index, 0))
                        }
                    }
                }

                Component {
                    id: notification
                    Item {
                        readonly property int stackDepth: Math.min(2, historyRow.stackCount - 1) * 5
                        height: card.height + stackDepth
                        Item {
                            visible: historyRow.stackCount > 1
                            anchors { left: parent.left; right: parent.right }
                            y: card.height - 3
                            height: parent.stackDepth + 3
                            clip: true
                            NotificationSurface {
                                visible: historyRow.stackCount > 2
                                anchors { left: parent.left; right: parent.right; leftMargin: 16; rightMargin: 16 }
                                y: -19
                                height: 32
                            }
                            NotificationSurface {
                                anchors { left: parent.left; right: parent.right; leftMargin: 8; rightMargin: 8 }
                                y: -24
                                height: 32
                            }
                        }
                        NotificationCard {
                            id: card
                            width: parent.width
                            entry: historyRow.model
                            feed: center.feed
                            row: historyRow.index
                            stackCount: historyRow.stackCount
                            showSource: !historyRow.model?.isInGroup || !historyRow.expanded || !!historyRow.model?.originName
                            onExpandGroup: center.setGroupExpanded(row, true)
                            onActiveFocusChanged: if (activeFocus) history.positionViewAtIndex(row, ListView.Contain)
                        }
                    }
                }
            }
        }

        NotificationSurface {
            visible: !center.hasHistory
            anchors { fill: parent; leftMargin: Theme.metrics.notificationSideInset; rightMargin: Theme.metrics.notificationSideInset; topMargin: 4; bottomMargin: 4 }
            Text {
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 12 }
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: I18n.strings.noNotifications
                textFormat: Text.PlainText
                color: Theme.palette.text.label
                font.family: Theme.textFont
                font.pixelSize: Theme.metrics.type.body
                font.weight: Font.DemiBold
            }
        }

        CapsuleButton {
            id: clearAll
            anchors { bottom: parent.bottom; bottomMargin: 4; horizontalCenter: parent.horizontalCenter }
            visible: center.hasHistory
            text: I18n.strings.clearAllNotifications
            onClicked: NotificationService.clearHistory()
            background: NotificationSurface {
                radius: height / 2
                hovered: clearAll.hovered || clearAll.down
                keyboardFocus: clearAll.visualFocus
            }
        }
    }
}
