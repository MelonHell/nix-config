import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import qs.design
import qs.i18n

StatusPopover {
    id: calendar
    width: 248
    readonly property date today: SystemStatus.clock.date
    readonly property var language: Qt.locale(I18n.language)
    property date page: today
    function shift(months) { page = new Date(page.getFullYear(), page.getMonth() + months, 1) }
    onAboutToShow: page = today

    component NavigationButton: Controls.ToolButton {
        id: button
        background: SelectionBackground {
            implicitWidth: 40
            implicitHeight: 40
            radius: 4
            highlighted: button.hovered || button.down || button.visualFocus
        }
    }

    contentItem: ColumnLayout {
        spacing: 2
        RowLayout {
            NavigationButton { text: "‹"; Accessible.name: I18n.strings.previousMonth; onClicked: calendar.shift(-1) }
            NavigationButton {
                Layout.fillWidth: true
                text: calendar.language.standaloneMonthName(calendar.page.getMonth(), Locale.LongFormat) + " " + calendar.page.getFullYear()
                Accessible.name: text + ", " + I18n.strings.today
                onClicked: calendar.page = calendar.today
            }
            NavigationButton { text: "›"; Accessible.name: I18n.strings.nextMonth; onClicked: calendar.shift(1) }
        }
        Controls.DayOfWeekRow {
            Layout.fillWidth: true
            locale: calendar.language
            font.family: Theme.textFont
            font.pixelSize: 11
        }
        Controls.MonthGrid {
            Layout.fillWidth: true
            Layout.preferredHeight: 162
            locale: calendar.language
            month: calendar.page.getMonth()
            year: calendar.page.getFullYear()
            delegate: Rectangle {
                required property var model
                radius: 6
                color: model.today ? Theme.colors.menuHighlight : "transparent"
                Text {
                    anchors.centerIn: parent
                    text: model.day
                    font.family: Theme.textFont
                    font.pixelSize: 13
                    color: model.month === calendar.page.getMonth() ? Theme.colors.controls.text : Theme.colors.controls.disabledText
                }
            }
        }
        Controls.ScrollView {
            visible: SystemStatus.history.count > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(210, cards.implicitHeight)
            clip: true
            contentWidth: availableWidth
            NotificationCards { id: cards; width: parent.width; feed: SystemStatus.history }
        }
    }
}
