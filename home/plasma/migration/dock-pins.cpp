#include <QCoreApplication>
#include <QDebug>
#include <QJsonArray>
#include <QJsonDocument>
#include <QSettings>
#include <QStandardPaths>
#include <QUrl>

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    const QString config = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation);
    QSettings dock(config + QStringLiteral("/quickshell/new-ui/dock.ini"), QSettings::IniFormat);
    if (dock.contains(QStringLiteral("launchers"))) {
        return 0;
    }

    const QSettings plasma(config + QStringLiteral("/kde.org/plasmashell.conf"), QSettings::IniFormat);
    const QString serialized = plasma.value(QStringLiteral("TahoeDock/serialized")).toString();
    if (serialized.isEmpty()) {
        return 0;
    }

    const QJsonDocument oldPins = QJsonDocument::fromJson(serialized.toUtf8());
    if (!oldPins.isArray()) {
        qWarning("Could not migrate the Tahoe dock: expected an array of launchers");
        return 0;
    }

    QJsonArray launchers;
    for (const QJsonValue &pin : oldPins.array()) {
        if (!pin.isString()) {
            qWarning("Could not migrate the Tahoe dock: expected a launcher URL");
            return 0;
        }
        if (QUrl(pin.toString()).fileName() != QLatin1String("org.kde.mac-tahoe-liquid-kde.apps.desktop")) {
            launchers.append(pin);
        }
    }

    // QSettings preserves a QJsonArray as an array even when it has zero or one element.
    dock.setValue(QStringLiteral("launchers"), launchers);
    dock.sync();
    if (dock.status() != QSettings::NoError) {
        qWarning("Could not save the migrated launchers to dock.ini");
        return 1;
    }
    return 0;
}
