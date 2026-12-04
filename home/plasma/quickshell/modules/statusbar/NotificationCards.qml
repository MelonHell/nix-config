import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import org.kde.notificationmanager as Notifications
import qs.design
import qs.i18n

Column {
    id: list
    required property Notifications.Notifications feed
    readonly property alias count: notices.count
    property bool isPopup: false
    spacing: 4
    Repeater {
        id: notices
        model: list.feed
        Rectangle {
            id: card
            required property int index
            required property var model
            width: list.width
            implicitHeight: details.implicitHeight + 14
            radius: 8
            color: list.isPopup ? Theme.colors.popupBackground : Theme.colors.menuDivider
            border.color: list.isPopup ? Theme.colors.menuEdge : "transparent"
            function row() { return list.feed.index(index, 0) }
            ColumnLayout {
                id: details
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 7 }
                spacing: 2
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: card.model.applicationName
                        font.family: Theme.textFont
                        font.pixelSize: 11
                        color: Theme.colors.controls.disabledText
                        elide: Text.ElideRight
                    }
                    Controls.ToolButton {
                        text: "×"
                        implicitHeight: 19
                        Accessible.name: I18n.strings.dismissNotification
                        onClicked: list.feed.close(card.row())
                    }
                }
                Text {
                    Layout.fillWidth: true
                    text: card.model.summary
                    textFormat: Text.PlainText
                    font.family: Theme.textFont
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    color: Theme.colors.controls.text
                    elide: Text.ElideRight
                    TapHandler { enabled: card.model.hasDefaultAction; onTapped: list.feed.invokeDefaultAction(card.row()) }
                }
                Text {
                    Layout.fillWidth: true
                    visible: !!text
                    text: card.model.body
                    textFormat: Text.StyledText
                    font.family: Theme.textFont
                    font.pixelSize: 12
                    color: Theme.colors.controls.text
                    maximumLineCount: 3
                    wrapMode: Text.Wrap
                    elide: Text.ElideRight
                }
                Flow {
                    Layout.fillWidth: true
                    Repeater {
                        model: card.model.actionLabels
                        Controls.ToolButton {
                            required property int index
                            required property string modelData
                            text: modelData
                            onClicked: list.feed.invokeAction(card.row(), card.model.actionNames[index])
                        }
                    }
                }
            }
            HoverHandler { id: hover }
            Timer {
                interval: card.model.timeout > 0 ? card.model.timeout : SystemStatus.notificationSettings.popupTimeout
                running: list.isPopup && card.model.timeout !== 0 && !hover.hovered
                onTriggered: list.feed.expire(card.row())
            }
        }
    }
}
