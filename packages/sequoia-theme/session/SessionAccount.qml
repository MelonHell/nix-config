import QtQuick

QtObject {
    property string loginName
    property string displayName
    property url avatarSource

    readonly property bool isMelonHell: loginName.toLowerCase() === "melonhell"
    readonly property string presentedName: displayName && displayName !== loginName
        ? displayName : (isMelonHell ? "MelonHell" : loginName)
    readonly property url presentedAvatar: isMelonHell ? Qt.resolvedUrl("avatar.png") : avatarSource
}
