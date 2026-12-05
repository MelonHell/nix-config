import QtQuick
import QtQuick.Controls.Basic as Controls
import qs.i18n

StatusButton {
    id: button
    required property Item popupAnchor
    symbol: SystemStatus.volumeIcon
    text: SystemStatus.audio ? I18n.strings.volumeLevel.arg(SystemStatus.volume) : I18n.strings.volume
    selected: sound.visible
    onClicked: selected ? sound.close() : sound.open()

    WheelHandler {
        enabled: !!SystemStatus.audio
        onWheel: event => {
            if (event.angleDelta.y !== 0) {
                SystemStatus.setVolume(SystemStatus.volume + 5 * event.angleDelta.y / 120)
                event.accepted = true
            }
        }
    }
    SoundPopover {
        id: sound
        parent: button.popupAnchor
        closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutsideParent
    }
}
