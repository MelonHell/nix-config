#pragma once

#include <KWindowEffects>
#include <QPainterPath>
#include <QQuickItem>
#include <QQuickWindow>
#include <qqmlintegration.h>

// Qt Controls creates a separate QQuickWindow for Popup.Window. Its client
// area, unlike a Quickshell PanelWindow, has no BackgroundEffect attachment.
class PopupBlur : public QQuickItem {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(int radius MEMBER radius NOTIFY radiusChanged)
public:
    explicit PopupBlur(QQuickItem *parent = nullptr) : QQuickItem(parent) {
        connect(this, &QQuickItem::windowChanged, this, &PopupBlur::updateRegion);
        connect(this, &QQuickItem::visibleChanged, this, &PopupBlur::updateRegion);
        connect(this, &PopupBlur::radiusChanged, this, &PopupBlur::updateRegion);
    }
signals:
    void radiusChanged();
protected:
    void geometryChange(const QRectF &now, const QRectF &before) override {
        QQuickItem::geometryChange(now, before);
        updateRegion();
    }
private:
    int radius = 0;
    void updateRegion() {
        if (!window() || window()->type() != Qt::Popup || !isVisible() || boundingRect().isEmpty()) return;
        QPainterPath outline;
        outline.addRoundedRect(mapRectToScene(boundingRect()), radius, radius);
        KWindowEffects::enableBlurBehind(window(), true, QRegion(outline.toFillPolygon().toPolygon()));
    }
};
