// SPDX-FileCopyrightText: 2026 Raye Linux
// SPDX-License-Identifier: GPL-3.0-or-later

#include "gpuusage.h"

#include <QDir>
#include <QFile>
#include <QSet>
#include <algorithm>
#include <cerrno>
#include <dirent.h>

namespace Raye::TaskManager
{

namespace
{
const QByteArray EnginePrefix = "drm-engine-";
const QByteArray CyclesPrefix = "drm-cycles-";
const QByteArray TotalCyclesPrefix = "drm-total-cycles-";

qulonglong leadingNumber(const QByteArray &value)
{
    return value.trimmed().split(' ').value(0).toULongLong();
}
}

DrmClient parseDrmFdinfo(const QByteArray &text)
{
    DrmClient c;
    for (const QByteArray &raw : text.split('\n')) {
        const int colon = raw.indexOf(':');
        if (colon < 0) {
            continue;
        }
        const QByteArray key = raw.left(colon);
        const QByteArray value = raw.mid(colon + 1).trimmed();
        if (key == "drm-driver") {
            c.driver = QString::fromUtf8(value);
        } else if (key == "drm-client-id") {
            c.id = QString::fromUtf8(value);
        } else if (key == "drm-pdev") {
            c.pdev = QString::fromUtf8(value);
        } else if (key == "drm-memory-vram") {
            // KiB, as the kernel documents it
            c.vramBytes = leadingNumber(value) * 1024;
        } else if (key.startsWith(TotalCyclesPrefix)) {
            c.engines[QString::fromUtf8(key.mid(TotalCyclesPrefix.size()))].total = leadingNumber(value);
        } else if (key.startsWith(CyclesPrefix)) {
            c.engines[QString::fromUtf8(key.mid(CyclesPrefix.size()))].used = leadingNumber(value);
        } else if (key.startsWith(EnginePrefix)) {
            c.engines[QString::fromUtf8(key.mid(EnginePrefix.size()))].used = leadingNumber(value);
        }
    }
    c.valid = !c.driver.isEmpty() && !c.id.isEmpty();
    return c;
}

QList<DrmClient> readDrmClients(const QString &procDir, bool *closed)
{
    if (closed) {
        // opened, not asked about: /proc decides at the opening
        errno = 0;
        DIR *dir = ::opendir(QFile::encodeName(procDir + QStringLiteral("/fd")).constData());
        *closed = !dir && (errno == EACCES || errno == EPERM);
        if (dir) {
            ::closedir(dir);
        }
    }
    QList<DrmClient> out;
    QSet<QString> seen;
    const QDir fds(procDir + QStringLiteral("/fd"));
    for (const QString &fd : fds.entryList(QDir::Files | QDir::System | QDir::NoDotAndDotDot)) {
        if (!QFile::symLinkTarget(fds.filePath(fd)).startsWith(QLatin1String("/dev/dri/"))) {
            continue;
        }
        QFile f(procDir + QStringLiteral("/fdinfo/") + fd);
        if (!f.open(QIODevice::ReadOnly)) {
            continue;
        }
        const DrmClient c = parseDrmFdinfo(f.readAll());
        if (c.valid && !seen.contains(c.key())) {
            seen.insert(c.key());
            out.append(c);
        }
    }
    return out;
}

bool hasEngineFigures(const QList<DrmClient> &clients)
{
    return std::any_of(clients.cbegin(), clients.cend(), [](const DrmClient &c) { return !c.engines.isEmpty(); });
}

double gpuPercent(const QList<DrmClient> &before, const QList<DrmClient> &after, double seconds)
{
    if (seconds <= 0) {
        return 0.0;
    }
    QHash<QString, const DrmClient *> was;
    for (const DrmClient &c : before) {
        was.insert(c.key(), &c);
    }
    double sum = 0.0;
    for (const DrmClient &now : after) {
        const auto it = was.constFind(now.key());
        if (it == was.constEnd()) {
            continue;
        }
        double busiest = 0.0;
        for (auto e = now.engines.constBegin(); e != now.engines.constEnd(); ++e) {
            const auto old = (*it)->engines.constFind(e.key());
            if (old == (*it)->engines.constEnd() || e->used < old->used) {
                continue;
            }
            const double used = double(e->used - old->used);
            double whole = seconds * 1e9;
            if (e->total > 0) {
                if (e->total <= old->total) {
                    continue;
                }
                whole = double(e->total - old->total);
            }
            busiest = std::max(busiest, used * 100.0 / whole);
        }
        sum += busiest;
    }
    return std::min(100.0, sum);
}

QHash<int, int> parseNvidiaPmon(const QByteArray &text)
{
    QHash<int, int> out;
    for (const QByteArray &raw : text.split('\n')) {
        const QList<QByteArray> f = raw.simplified().split(' ');
        // gpu pid type sm mem enc dec jpg ofa command
        if (f.size() < 7 || f.at(0).startsWith('#')) {
            continue;
        }
        bool okPid = false;
        const int pid = f.at(1).toInt(&okPid);
        if (!okPid || pid <= 0) {
            continue;
        }
        int busiest = -1;
        for (int column : {3, 5, 6}) {
            bool ok = false;
            const int v = f.at(column).toInt(&ok);
            if (ok) {
                busiest = std::max(busiest, v);
            }
        }
        if (busiest >= 0) {
            out[pid] = std::min(100, out.value(pid, 0) + busiest);
        }
    }
    return out;
}

QStringList nvidiaPmonArguments()
{
    return {QStringLiteral("pmon"), QStringLiteral("-s"), QStringLiteral("u"), QStringLiteral("-d"), QStringLiteral("1")};
}

double combineGpu(double drm, int nvidia)
{
    return std::max(drm, double(nvidia));
}

double gpuWithoutFigure(bool drm, bool nvidia, bool closed)
{
    if (drm && closed) {
        return -1.0;
    }
    return drm || nvidia ? 0.0 : -1.0;
}

} // namespace Raye::TaskManager
