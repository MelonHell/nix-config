import QtQuick
import org.kde.coreaddons as KCoreAddons

import "session" as Sequoia

Item {
    property int stage

    KCoreAddons.KUser {
        id: account
    }

    Sequoia.SessionBackdrop {
        id: sessionBackdrop

        anchors.fill: parent
    }

    Sequoia.SessionClock {
        backdrop: sessionBackdrop
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.09)
    }

    Sequoia.SessionProgress {
        accountName: account.fullName || account.loginName
        avatarSource: account.faceIconUrl
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height - Math.round(parent.height * 0.08) - height
    }
}
