#include "desktopmenu.h"

#include <QAction>
#include <QEvent>
#include <QFileInfo>
#include <QMenu>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QStandardPaths>

DesktopMenu::DesktopMenu(QMenu *root, QObject *parent)
    : QObject(parent), m_root(root)
{
}

DesktopMenu::~DesktopMenu()
{
    if (m_popup) {
        delete m_popup.data(); // Destroy the controls while their QML engine is still alive.
        if (m_root) // The desktop window can disappear with a menu still open.
            Q_EMIT m_root->aboutToHide();
    }
}

bool DesktopMenu::open(QMenu *menu, QQuickItem *parent, const QPoint &globalPos)
{
    if (!parent || !parent->window() || menu->isEmpty())
        return false;

    const QString entry = QStringLiteral("modules/desktop/PlasmaMenu.qml");
    const QString active = QStandardPaths::writableLocation(QStandardPaths::RuntimeLocation)
        + QStringLiteral("/new-ui-shell/") + entry;
    const QString path = QFileInfo::exists(active) ? active : QStandardPaths::locate(
        QStandardPaths::GenericConfigLocation, QStringLiteral("quickshell/new-ui/") + entry);
    if (path.isEmpty())
        return false;

    // A per-invocation engine also reads live QML edits on the next right click.
    auto *session = new DesktopMenu(menu, parent->window());
    auto *engine = new QQmlEngine(session);
    QQmlComponent component(engine, QUrl::fromLocalFile(path));
    auto *anchor = new QQuickItem(parent->window()->contentItem());
    anchor->setParent(session);
    anchor->setPosition(anchor->parentItem()->mapFromGlobal(globalPos));
    anchor->setSize(QSizeF(1, 1)); // Wayland positions a popup relative to its parent item.
    QQmlEngine::setObjectOwnership(menu, QQmlEngine::CppOwnership);
    QObject *popup = component.createWithInitialProperties({
        {QStringLiteral("parent"), QVariant::fromValue(anchor)},
        {QStringLiteral("presenter"), QVariant::fromValue(session)},
        {QStringLiteral("nativeMenu"), QVariant::fromValue(menu)},
    });
    if (!popup) {
        qWarning() << "Cannot load desktop context menu:" << component.errors();
        delete session;
        return false;
    }
    session->m_popup = popup;
    QMetaObject::invokeMethod(popup, "open");
    return true;
}

QVariantList DesktopMenu::actions(QObject *object)
{
    QVariantList result;
    auto *menu = qobject_cast<QMenu *>(object);
    if (!menu)
        return result;
    QAction *divider = nullptr;
    for (QAction *action : menu->actions()) {
        if (!action->isVisible())
            continue;
        QQmlEngine::setObjectOwnership(action, QQmlEngine::CppOwnership);
        if (action->isSeparator() && action->text().isEmpty()) {
            divider = action;
            continue;
        }
        if (divider && !result.isEmpty())
            result.append(QVariant::fromValue(divider));
        divider = nullptr;
        result.append(QVariant::fromValue(action));
    }
    return result;
}

QObject *DesktopMenu::submenu(QObject *object) const
{
    auto *action = qobject_cast<QAction *>(object);
    QMenu *menu = action ? action->menu() : nullptr;
    if (menu)
        QQmlEngine::setObjectOwnership(menu, QQmlEngine::CppOwnership);
    return menu;
}

bool DesktopMenu::separator(QObject *object) const
{
    auto *action = qobject_cast<QAction *>(object);
    return action && action->isSeparator();
}

QString DesktopMenu::shortcut(QObject *object) const
{
    auto *action = qobject_cast<QAction *>(object);
    return action ? action->shortcut().toString(QKeySequence::NativeText) : QString();
}

void DesktopMenu::prepare(QObject *object)
{
    if (auto *menu = qobject_cast<QMenu *>(object)) {
        menu->installEventFilter(this);
        Q_EMIT menu->aboutToShow();
    }
}

void DesktopMenu::closed(QObject *object)
{
    if (auto *menu = qobject_cast<QMenu *>(object)) {
        menu->removeEventFilter(this);
        if (menu == m_root) {
            m_root.clear();
            deleteLater();
        }
        Q_EMIT menu->aboutToHide();
    }
}

bool DesktopMenu::eventFilter(QObject *watched, QEvent *event)
{
    if ((event->type() == QEvent::ActionAdded || event->type() == QEvent::ActionRemoved
         || event->type() == QEvent::ActionChanged) && !m_queued.contains(watched)) {
        m_queued.insert(watched);
        QMetaObject::invokeMethod(this, [this, watched, menu = QPointer<QObject>(watched)] {
            m_queued.remove(watched);
            if (menu)
                Q_EMIT itemsChanged(menu);
        }, Qt::QueuedConnection);
    }
    return false;
}
