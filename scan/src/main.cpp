// SPDX-FileCopyrightText: 2026 Raye Linux
// SPDX-License-Identifier: GPL-3.0-or-later

// raye-scan. `--device NAME` starts with that scanner chosen.

#include "raye-apps-version.h"
#include "scancontroller.h"

#include <KDBusService>
#include <KLocalizedContext>
#include <KLocalizedString>

#include <QApplication>
#include <QCommandLineParser>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QWindow>

int main(int argc, char **argv)
{
    // widgets, for the file dialog of the desktop that fits
    QApplication app(argc, argv);
    QApplication::setApplicationName(QStringLiteral("raye-scan"));
    QApplication::setOrganizationName(QStringLiteral("raye"));
    QApplication::setOrganizationDomain(QStringLiteral("raye.org"));
    QApplication::setApplicationVersion(QStringLiteral(RAYE_APPS_VERSION));
    KLocalizedString::setApplicationDomain(QByteArrayLiteral(TRANSLATION_DOMAIN));
    QApplication::setApplicationDisplayName(i18n("Scan"));
    QApplication::setDesktopFileName(QStringLiteral("org.raye.scan"));
    QApplication::setWindowIcon(QIcon::fromTheme(QStringLiteral("org.raye.scan")));

    QCommandLineParser parser;
    parser.addHelpOption();
    parser.addOption({QStringLiteral("device"), i18n("Scan with this scanner"), QStringLiteral("name")});
    parser.process(app);

    KDBusService service(KDBusService::Unique | KDBusService::NoExitOnFailure);

    ScanController controller;
    if (parser.isSet(QStringLiteral("device")))
        controller.setDevice(parser.value(QStringLiteral("device")));
    controller.refresh();

    QQmlApplicationEngine engine;
    engine.rootContext()->setContextObject(new KLocalizedContext(&engine));
    engine.rootContext()->setContextProperty(QStringLiteral("scan"), &controller);
    engine.loadFromModule("org.raye.scan", "Main");
    if (engine.rootObjects().isEmpty())
        return 1;

    QObject::connect(&service, &KDBusService::activateRequested, &engine, [&engine, &controller](const QStringList &args, const QString &) {
        if (auto *window = qobject_cast<QWindow *>(engine.rootObjects().constFirst())) {
            window->show();
            window->raise();
            window->requestActivate();
        }
        const int at = int(args.indexOf(QStringLiteral("--device")));
        if (at >= 0 && at + 1 < args.size())
            controller.setDevice(args.at(at + 1));
    });
    return QApplication::exec();
}
