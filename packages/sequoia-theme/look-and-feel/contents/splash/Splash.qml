import QtQuick
import org.kde.coreaddons as KCoreAddons

import "session" as Sequoia

Item {
    property int stage

    KCoreAddons.KUser {
        id: account
    }

    Sequoia.SessionAccount {
        id: presentation

        loginName: account.loginName
        displayName: account.fullName
        avatarSource: account.faceIconUrl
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
        accountName: presentation.presentedName
        avatarSource: presentation.presentedAvatar
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.91 - height / 2)
    }
}
