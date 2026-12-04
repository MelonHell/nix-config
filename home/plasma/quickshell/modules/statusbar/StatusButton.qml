import QtQuick
import QtQuick.Controls.Basic as Controls
import Quickshell.Widgets
import qs.design

Controls.ToolButton {
    id: button
    property string symbol
    property string imageSource
    property bool selected
    function openMenu(menu, x = width - menu.width) {
        menu.topInset = Theme.menuBarPopupGap
        menu.popup(button, x, height)
    }
    height: Theme.menuBarHeight
    hoverEnabled: true
    horizontalPadding: 7
    verticalPadding: 0
    font.family: Theme.textFont
    font.pixelSize: 13
    font.weight: Font.Medium
    implicitWidth: contentItem.implicitWidth + horizontalPadding * 2
    Accessible.name: text
    contentItem: Item {
        implicitWidth: button.imageSource || button.symbol ? 17 : label.implicitWidth
        Text {
            id: label
            anchors.horizontalCenter: parent.horizontalCenter
            y: Theme.menuBarBaseline - baselineOffset
            visible: !button.imageSource && !button.symbol
            text: button.text
            font: button.font
            color: Theme.colors.barText
        }
        IconImage { anchors.centerIn: parent; visible: !!button.imageSource; implicitSize: 16; source: button.imageSource }
        StatusSymbol { anchors.centerIn: parent; visible: !!button.symbol; symbol: button.symbol }
    }
    background: BarButtonBackground {
        hovered: button.hovered
        active: button.down || button.selected || button.visualFocus
    }
}
