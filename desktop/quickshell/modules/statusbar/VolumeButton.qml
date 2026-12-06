import QtQuick
import QtQuick.Controls.Basic as Controls
import qs.i18n
import qs.services

StatusButton {
    id: button
    required property Item popupAnchor
    symbol: AudioService.volumeIcon
    text: AudioService.audio ? I18n.strings.volumeLevel.arg(AudioService.volume) : I18n.strings.volume
    selected: sound.visible
    onClicked: selected ? sound.close() : sound.open()

    WheelHandler {
        enabled: !!AudioService.audio
        onWheel: event => {
            if (event.angleDelta.y !== 0) {
                AudioService.setVolume(AudioService.volume + 5 * event.angleDelta.y / 120)
                event.accepted = true
            }
        }
    }
    SoundPopover {
        id: sound
        anchorItem: button.popupAnchor
        closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutsideParent
    }
}
