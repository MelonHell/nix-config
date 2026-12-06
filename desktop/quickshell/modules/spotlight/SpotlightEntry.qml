import QtQuick
import QtQuick.Controls.Basic as Controls
import org.kde.kirigami as Kirigami
import qs.design
import qs.i18n

Controls.ItemDelegate {
    id: entry
    required property var modelData
    required property bool selected
    required property int index
    property bool asTile: false
    readonly property bool titleTruncated: caption.truncated
    readonly property color detailColor: selected ? Theme.palette.text.label : Theme.palette.text.secondaryLabel
    signal pinRequested(point position)
    // Only a moving pointer selects: entries scrolling under a still one must not take the selection.
    signal pointerMoved(point scenePosition)
    readonly property string kindLabel: {
        switch (modelData.kind) {
        case "application": return I18n.strings.spotlightApplication
        case "window": return I18n.strings.spotlightWindow
        case "file": return I18n.strings.spotlightFile
        case "calculation": return I18n.strings.spotlightCalculation
        default: return ""
        }
    }

    text: modelData.title
    focusPolicy: Qt.NoFocus
    Accessible.name: text
    Accessible.description: asTile ? "" : [kindLabel, modelData.subtitle].filter(Boolean).join(" · ")
    Accessible.selectable: true
    Accessible.selected: selected
    padding: 8
    background: Rectangle {
        radius: 9
        color: entry.selected ? Theme.palette.selection.activeBackground : "transparent"
    }

    contentItem: Item {
        Kirigami.Icon {
            id: icon
            width: entry.asTile ? 50 : 28
            height: width
            anchors.horizontalCenter: entry.asTile ? parent.horizontalCenter : undefined
            anchors.verticalCenter: entry.asTile ? undefined : parent.verticalCenter
            source: entry.modelData.icon || "application-x-executable"
            fallback: "application-x-executable"
        }

        Column {
            anchors {
                left: entry.asTile ? parent.left : icon.right
                leftMargin: entry.asTile ? 0 : 10
                right: entry.asTile ? parent.right : category.left
                rightMargin: !entry.asTile && category.visible ? 12 : 0
                bottom: entry.asTile ? parent.bottom : undefined
                verticalCenter: entry.asTile ? undefined : parent.verticalCenter
            }
            spacing: 2
            Text {
                id: caption
                width: parent.width
                text: entry.text
                textFormat: Text.PlainText
                horizontalAlignment: entry.asTile ? Text.AlignHCenter : Text.AlignLeft
                elide: Text.ElideRight
                color: entry.selected ? Theme.palette.selection.foreground : Theme.palette.text.label
                font.family: Theme.textFont
                font.pixelSize: entry.asTile ? 12 : 14
            }
            Text {
                width: parent.width
                text: entry.modelData.subtitle || ""
                textFormat: Text.PlainText
                visible: !entry.asTile && text.length > 0
                elide: Text.ElideRight
                color: entry.detailColor
                font.family: Theme.textFont
                font.pixelSize: Theme.metrics.type.caption
            }
        }

        Text {
            id: category
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            width: visible ? Math.min(implicitWidth, parent.width / 3) : 0
            visible: !entry.asTile && text.length > 0
            text: entry.kindLabel
            elide: Text.ElideRight
            color: entry.detailColor
            font.family: Theme.textFont
            font.pixelSize: Theme.metrics.type.caption
        }
    }

    HoverHandler {
        onPointChanged: if (hovered) entry.pointerMoved(point.scenePosition)
    }

    TapHandler {
        enabled: !!entry.modelData.desktopId
        acceptedButtons: Qt.RightButton
        onTapped: point => entry.pinRequested(point.position)
    }
}
