import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import qs.design
import qs.i18n

StatusPopover {
    id: calendar
    preferredWidth: 248
    closeOnOpener: false
    readonly property date today: SystemStatus.clock.date
    readonly property var language: Qt.locale(I18n.language)
    property date page: today
    function shift(months) { page = new Date(page.getFullYear(), page.getMonth() + months, 1) }
    onAboutToShow: page = today

    component NavigationButton: Controls.ToolButton {
        id: button
        background: ControlBackground {
            implicitWidth: 40
            implicitHeight: 40
            radius: Theme.metrics.controlRadius
            hovered: button.hovered
            pressed: button.down
            focused: button.visualFocus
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
            font.pixelSize: Theme.metrics.type.caption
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
                color: model.today ? Theme.palette.control.accentFill : "transparent"
                Text {
                    anchors.centerIn: parent
                    text: model.day
                    font.family: Theme.textFont
                    font.pixelSize: Theme.metrics.type.body
                    color: model.today ? Theme.palette.selection.foreground
                        : model.month === calendar.page.getMonth() ? Theme.palette.text.label : Theme.palette.text.secondaryLabel
                }
            }
        }
    }
}
