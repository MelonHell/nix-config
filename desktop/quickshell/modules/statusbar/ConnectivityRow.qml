import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import qs.design

Controls.Button {
    id: row

    property string detail: ""
    property string actionLabel: ""
    property bool connected: false

    Layout.fillWidth: true
    padding: 8
    hoverEnabled: true
    Accessible.name: [text, detail, actionLabel].filter(Boolean).join(", ")

    contentItem: RowLayout {
        spacing: 8

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Text {
                Layout.fillWidth: true
                text: row.text
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font.family: Theme.textFont
                font.pixelSize: Theme.metrics.type.body
                font.bold: row.connected
                color: Theme.colors.controls.text
            }

            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: row.detail
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font.family: Theme.textFont
                font.pixelSize: Theme.metrics.type.caption
                color: Theme.colors.controls.disabledText
            }
        }

        Text {
            visible: text.length > 0
            text: row.actionLabel
            font.family: Theme.textFont
            font.pixelSize: Theme.metrics.type.supporting
            color: row.enabled ? Theme.colors.controls.text : Theme.colors.controls.disabledText
        }
    }

    background: Rectangle {
        radius: 7
        color: row.enabled && (row.hovered || row.activeFocus || row.down) ? Theme.colors.controlHighlight
            : row.connected ? Theme.colors.selection : "transparent"
    }
}
