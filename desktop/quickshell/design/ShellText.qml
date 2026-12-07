import QtQuick

Text {
    enum Role { Body, Supporting, Caption }

    property int role: ShellText.Body

    textFormat: Text.PlainText
    font.family: Theme.textFont
    font.pixelSize: role === ShellText.Supporting ? Theme.metrics.type.supporting
        : role === ShellText.Caption ? Theme.metrics.type.caption : Theme.metrics.type.body
    color: Theme.palette.text.label
}
