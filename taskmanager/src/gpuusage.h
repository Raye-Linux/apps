// SPDX-FileCopyrightText: 2026 Raye Linux
// SPDX-License-Identifier: GPL-3.0-or-later

// What one process asks of the graphics card, for the GPU column.
//
// AMD and Intel drivers (and Xe, MSM, Panfrost) print what each client of
// the card has used in /proc/<pid>/fdinfo/<fd>, as "drm-engine-<name>: N ns"
// or, for Xe, as cycles with their own total. NVIDIA's driver prints none
// of it there: `nvidia-smi pmon` gives a share per process instead.
//
// The share of a process is that of its busiest engine, as Windows shows
// it, and a process with several clients adds them up to 100 at most.
// Nothing here says a word to the user.

#pragma once

#include <QByteArray>
#include <QHash>
#include <QList>
#include <QString>
#include <QStringList>

namespace Raye::TaskManager
{

struct DrmEngine {
    qulonglong used = 0; // nanoseconds, or cycles
    qulonglong total = 0; // cycles of the whole engine; 0 when used is in nanoseconds
};

struct DrmClient {
    bool valid = false;
    QString driver; // drm-driver
    QString id; // drm-client-id
    QString pdev; // drm-pdev
    QHash<QString, DrmEngine> engines;
    qulonglong vramBytes = 0;

    // one open client of one card
    QString key() const
    {
        return driver + QLatin1Char('/') + pdev + QLatin1Char('/') + id;
    }
};

// One fdinfo file. valid is false when it is not a DRM client's.
DrmClient parseDrmFdinfo(const QByteArray &text);

// Every distinct DRM client the process (the /proc/<pid> directory) has
// open. Only descriptors that point at /dev/dri are read.
QList<DrmClient> readDrmClients(const QString &procDir);

// Percent of the card the process used between two readings: the busiest
// engine of each client, summed, 100 at most. A client with no earlier
// reading, or whose counter went back, counts as 0.
double gpuPercent(const QList<DrmClient> &before, const QList<DrmClient> &after, double seconds);

// "# gpu pid type sm mem enc dec ..." lines of `nvidia-smi pmon`: the
// busiest of sm, enc and dec per process, summed over cards, 100 at most.
QHash<int, int> parseNvidiaPmon(const QByteArray &text);
QStringList nvidiaPmonArguments();

// The figure of a row from both sources; -1 when neither gave one.
double combineGpu(double drm, int nvidia);

} // namespace Raye::TaskManager
