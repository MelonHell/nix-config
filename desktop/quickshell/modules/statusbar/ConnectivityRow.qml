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
                color: Theme.palette.text.label
            }

            Text {
                Layout.fillWidth: true
                visible: text.length > 0
                text: row.detail
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font.family: Theme.textFont
                font.pixelSize: Theme.metrics.type.caption
                color: Theme.palette.text.secondaryLabel
            }
        }

        Text {
            visible: text.length > 0
            text: row.actionLabel
            font.family: Theme.textFont
            font.pixelSize: Theme.metrics.type.supporting
            color: row.enabled ? Theme.palette.text.label : Theme.palette.text.tertiaryLabel
        }
    }

    background: ControlBackground {
        radius: 7
        color: row.connected ? Theme.palette.selection.inactiveBackground : "transparent"
        hovered: row.enabled && row.hovered
        pressed: row.down
        focused: row.visualFocus
    }
}
