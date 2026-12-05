import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import org.kde.coreaddons as CoreAddons
import org.kde.notificationmanager as Notifications
import qs.design
import qs.i18n

ColumnLayout {
    id: row

    required property Notifications.Job jobDetails

    readonly property bool running: jobDetails?.state === Notifications.Notifications.JobStateRunning
    readonly property bool paused: jobDetails?.state === Notifications.Notifications.JobStateSuspended
    readonly property bool canPause: !!jobDetails?.suspendable
    readonly property bool canCancel: !!jobDetails?.killable
    readonly property bool hasProgress: jobDetails?.totalBytes > 0 || jobDetails?.totalFiles > 0
        || jobDetails?.totalItems > 0 || jobDetails?.percentage > 0
    readonly property string title: jobDetails?.summary || jobDetails?.applicationName || I18n.strings.fileOperation
    readonly property string detail: {
        if (!jobDetails)
            return ""
        if (jobDetails.descriptionValue1 || jobDetails.descriptionValue2)
            return jobDetails.descriptionValue1 || jobDetails.descriptionValue2
        const nativeText = jobDetails.text
        return nativeText.includes("<a href=") ? "" : nativeText
    }
    readonly property string transferSize: {
        if (!jobDetails)
            return ""
        const processed = CoreAddons.Format.formatByteSize(jobDetails.processedBytes, 1)
        if (jobDetails.totalBytes > 0)
            return I18n.strings.fileOperationAmount.arg(processed)
                .arg(CoreAddons.Format.formatByteSize(jobDetails.totalBytes, 1))
        if (jobDetails.processedBytes > 0)
            return processed
        return ""
    }
    readonly property string transferTime: {
        if (paused)
            return I18n.strings.fileOperationPaused
        if (!running)
            return ""
        if (!jobDetails.speed)
            return I18n.strings.fileOperationEstimating
        const speed = I18n.strings.fileOperationSpeed.arg(CoreAddons.Format.formatByteSize(jobDetails.speed, 1))
        if (jobDetails.totalBytes <= jobDetails.processedBytes)
            return speed
        const seconds = Math.ceil((jobDetails.totalBytes - jobDetails.processedBytes) / jobDetails.speed)
        return speed + " · " + I18n.strings.fileOperationRemaining.arg(CoreAddons.Format.formatDuration(seconds * 1000))
    }

    visible: running || paused
    spacing: 5

    function changeJob(cancel: bool) {
        const job = jobDetails
        if (!job || (!running && !paused))
            return
        if (cancel && job.killable)
            job.kill()
        else if (!cancel && job.suspendable) {
            if (paused)
                job.resume()
            else
                job.suspend()
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Controls.Label {
            Layout.fillWidth: true
            text: row.title
            textFormat: Text.PlainText
            font.weight: Font.Medium
            elide: Text.ElideRight
        }
        Controls.Label {
            visible: row.hasProgress
            text: I18n.strings.fileOperationPercent.arg(progress.value)
            color: Theme.colors.notificationSecondaryText
            font.pixelSize: Theme.metrics.type.caption
        }
    }

    Controls.Label {
        Layout.fillWidth: true
        visible: !!text && text !== row.title
        text: row.detail
        textFormat: Text.PlainText
        color: Theme.colors.notificationSecondaryText
        font.pixelSize: Theme.metrics.type.caption
        elide: Text.ElideMiddle
    }

    Controls.ProgressBar {
        id: progress
        Layout.fillWidth: true
        implicitHeight: 5
        padding: 0
        to: 100
        value: row.jobDetails?.percentage ?? 0
        indeterminate: !row.hasProgress
        Accessible.name: row.title
        Accessible.description: row.transferTime

        background: Rectangle {
            radius: height / 2
            color: Theme.colors.progressTrack
        }
        contentItem: Item {
            Rectangle {
                anchors.left: progress.mirrored ? undefined : parent.left
                anchors.right: progress.mirrored ? parent.right : undefined
                height: parent.height
                width: progress.indeterminate ? 0 : progress.position * parent.width
                radius: height / 2
                color: Theme.colors.progressFill
            }
        }
    }

    Controls.Label {
        Layout.fillWidth: true
        visible: !!text
        text: row.transferSize && row.transferTime ? row.transferSize + " · " + row.transferTime
            : row.transferSize || row.transferTime
        color: Theme.colors.notificationSecondaryText
        font.pixelSize: Theme.metrics.type.caption
        wrapMode: Text.Wrap
    }

    RowLayout {
        Layout.alignment: Qt.AlignRight
        visible: row.canPause || row.canCancel
        spacing: 6

        CapsuleButton {
            visible: row.canPause
            text: row.paused ? I18n.strings.fileOperationResume : I18n.strings.fileOperationPause
            onClicked: row.changeJob(false)
        }
        CapsuleButton {
            visible: row.canCancel
            text: I18n.strings.fileOperationCancel
            onClicked: row.changeJob(true)
        }
    }
}
