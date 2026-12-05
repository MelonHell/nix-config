#include "applicationlauncher.h"

#include <KIO/ApplicationLauncherJob>
#include <KIO/CommandLauncherJob>
#include <KIO/OpenUrlJob>
#include <KService>
#include <KServiceAction>
#include <QDebug>

namespace
{
void startJob(KJob *job, const QString &target)
{
    QObject::connect(job, &KJob::result, job, [target](KJob *finished) {
        if (finished->error()) {
            qWarning().noquote() << "Could not launch" << target << finished->errorString();
        }
    });
    job->start();
}
}

bool ApplicationLauncher::launch(const QString &desktopId, const QString &actionId)
{
    const auto service = KService::serviceByStorageId(
        desktopId.endsWith(QStringLiteral(".desktop")) ? desktopId : desktopId + QStringLiteral(".desktop"));
    if (!service) {
        qWarning().noquote() << "Desktop entry not found:" << desktopId;
        return false;
    }

    if (actionId.isEmpty()) {
        startJob(new KIO::ApplicationLauncherJob(service), desktopId);
        return true;
    }

    for (const auto &action : service->actions()) {
        if (action.name() == actionId) {
            startJob(new KIO::ApplicationLauncherJob(action), desktopId + u':' + actionId);
            return true;
        }
    }
    qWarning().noquote() << "Desktop action not found:" << desktopId << actionId;
    return false;
}

void ApplicationLauncher::run(const QString &program, const QStringList &arguments)
{
    startJob(new KIO::CommandLauncherJob(program, arguments), program);
}

void ApplicationLauncher::open(const QUrl &url)
{
    const auto target = url.isRelative() ? QUrl::fromLocalFile(url.toString()) : url;
    auto *job = new KIO::OpenUrlJob(target);
    job->setRunExecutables(false);
    startJob(job, target.toDisplayString());
}
