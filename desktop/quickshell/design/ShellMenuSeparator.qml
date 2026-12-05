import QtQuick
import QtQuick.Controls.Basic as Controls

Controls.MenuSeparator {
    horizontalPadding: 8
    verticalPadding: 3
    contentItem: Rectangle { implicitHeight: 1; color: Theme.palette.state.separator }
    background: null
}
