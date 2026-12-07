import QtQuick
import qs.design

StatusPopover {
    id: popup

    default property alias body: scroll.body
    property alias bodySpacing: scroll.bodySpacing
    property int maximumBodyHeight: 350

    height: Math.min(scroll.bodyImplicitHeight, Math.max(1, Math.min(maximumBodyHeight,
        (controller?.screen?.height ?? 480) - Theme.metrics.menuBarHeight - topPadding - bottomPadding - 8)))
        + topPadding + bottomPadding

    function resetScroll(): void {
        scroll.contentItem.contentY = 0
    }

    contentItem: ShellScrollView { id: scroll }
}
