// SPDX-FileCopyrightText: 2026 Raye Linux
// SPDX-License-Identifier: GPL-3.0-or-later

// The per-process graphics figure: DRM fdinfo for AMD and Intel, nvidia-smi
// pmon for NVIDIA, against files and lines of their own.

#include "gpuusage.h"

#include <QDir>
#include <QFile>
#include <QTemporaryDir>
#include <QTest>

#include <unistd.h>

using namespace Raye::TaskManager;

namespace
{
void write(const QString &path, const QByteArray &text)
{
    QDir().mkpath(path.left(path.lastIndexOf(QLatin1Char('/'))));
    QFile f(path);
    QVERIFY(f.open(QIODevice::WriteOnly));
    f.write(text);
}

const QByteArray amdFdinfo = "pos:\t0\nflags:\t02100002\nmnt_id:\t26\nino:\t405\n"
                             "drm-driver:\tamdgpu\ndrm-client-id:\t7\ndrm-pdev:\t0000:03:00.0\n"
                             "drm-memory-vram:\t2048 KiB\ndrm-engine-gfx:\t1000000000 ns\n"
                             "drm-engine-compute:\t0 ns\n";
}

class TestGpuUsage : public QObject
{
    Q_OBJECT

private Q_SLOTS:
    void amdClientIsParsedWithItsEngines()
    {
        const DrmClient c = parseDrmFdinfo(amdFdinfo);
        QVERIFY(c.valid);
        QCOMPARE(c.driver, QStringLiteral("amdgpu"));
        QCOMPARE(c.id, QStringLiteral("7"));
        QCOMPARE(c.pdev, QStringLiteral("0000:03:00.0"));
        QCOMPARE(c.engines.value(QStringLiteral("gfx")).used, 1000000000ull);
        QCOMPARE(c.vramBytes, 2048ull * 1024);
    }

    void aFileThatIsNotDrmIsNoClient()
    {
        QVERIFY(!parseDrmFdinfo("pos:\t0\nflags:\t02\nmnt_id:\t26\n").valid);
        QVERIFY(!parseDrmFdinfo("").valid);
    }

    void xeCyclesCarryTheirOwnTotal()
    {
        const DrmClient c = parseDrmFdinfo("drm-driver:\txe\ndrm-client-id:\t3\ndrm-pdev:\t0000:00:02.0\n"
                                           "drm-cycles-rcs:\t500\ndrm-total-cycles-rcs:\t1000\n");
        QVERIFY(c.valid);
        QCOMPARE(c.engines.value(QStringLiteral("rcs")).used, 500ull);
        QCOMPARE(c.engines.value(QStringLiteral("rcs")).total, 1000ull);
    }

    // a duplicated descriptor shows the same client twice: one process
    // must not count twice
    void aClientSeenOnTwoDescriptorsCountsOnce()
    {
        QTemporaryDir root;
        QVERIFY(root.isValid());
        const QString dir = root.path() + QStringLiteral("/42");
        write(dir + QStringLiteral("/fdinfo/5"), amdFdinfo);
        write(dir + QStringLiteral("/fdinfo/6"), amdFdinfo);
        write(dir + QStringLiteral("/fdinfo/7"), "pos:\t0\n");
        QVERIFY(QDir().mkpath(dir + QStringLiteral("/fd")));
        QVERIFY(QFile::link(QStringLiteral("/dev/dri/renderD128"), dir + QStringLiteral("/fd/5")));
        QVERIFY(QFile::link(QStringLiteral("/dev/dri/renderD128"), dir + QStringLiteral("/fd/6")));
        QVERIFY(QFile::link(QStringLiteral("/dev/null"), dir + QStringLiteral("/fd/7")));
        const QList<DrmClient> clients = readDrmClients(dir);
        QCOMPARE(clients.size(), 1);
    }

    void aDescriptorThatIsNotAGraphicsNodeIsNotRead()
    {
        QTemporaryDir root;
        QVERIFY(root.isValid());
        const QString dir = root.path() + QStringLiteral("/42");
        write(dir + QStringLiteral("/fdinfo/5"), amdFdinfo);
        QVERIFY(QDir().mkpath(dir + QStringLiteral("/fd")));
        QVERIFY(QFile::link(QStringLiteral("/tmp/not-a-card"), dir + QStringLiteral("/fd/5")));
        QVERIFY(readDrmClients(dir).isEmpty());
    }

    void theBusiestEngineIsTheProcessShare()
    {
        DrmClient before = parseDrmFdinfo(amdFdinfo);
        DrmClient after = before;
        // half a second of gfx and a quarter of compute in one second
        after.engines[QStringLiteral("gfx")].used += 500000000ull;
        after.engines[QStringLiteral("compute")].used += 250000000ull;
        QCOMPARE(gpuPercent({before}, {after}, 1.0), 50.0);
    }

    void twoClientsOfOneProcessAddUpButNeverPassAHundred()
    {
        DrmClient a = parseDrmFdinfo(amdFdinfo);
        DrmClient b = a;
        b.id = QStringLiteral("8");
        DrmClient a2 = a;
        DrmClient b2 = b;
        a2.engines[QStringLiteral("gfx")].used += 800000000ull;
        b2.engines[QStringLiteral("gfx")].used += 700000000ull;
        QCOMPARE(gpuPercent({a, b}, {a2, b2}, 1.0), 100.0);
    }

    void aClientThatAppearedNowHasNoPastToCompareWith()
    {
        const DrmClient c = parseDrmFdinfo(amdFdinfo);
        QCOMPARE(gpuPercent({}, {c}, 1.0), 0.0);
    }

    void aCounterThatWentBackwardsIsIgnored()
    {
        DrmClient before = parseDrmFdinfo(amdFdinfo);
        DrmClient after = before;
        after.engines[QStringLiteral("gfx")].used = 10;
        QCOMPARE(gpuPercent({before}, {after}, 1.0), 0.0);
    }

    void cyclesUseTheirOwnTotalNotTheClock()
    {
        DrmClient before = parseDrmFdinfo("drm-driver:\txe\ndrm-client-id:\t3\ndrm-pdev:\tp\n"
                                          "drm-cycles-rcs:\t100\ndrm-total-cycles-rcs:\t1000\n");
        DrmClient after = parseDrmFdinfo("drm-driver:\txe\ndrm-client-id:\t3\ndrm-pdev:\tp\n"
                                         "drm-cycles-rcs:\t300\ndrm-total-cycles-rcs:\t2000\n");
        QCOMPARE(gpuPercent({before}, {after}, 5.0), 20.0);
    }

    void pmonGivesTheBusiestOfSmEncDec()
    {
        const QByteArray out = "# gpu         pid   type     sm    mem    enc    dec    jpg    ofa    command \n"
                               "# Idx           #    C/G      %      %      %      %      %      %    name \n"
                               "    0       1234     G     12      5      -      -      -      -    Xorg\n"
                               "    0       5678     C      -      -      -      -      -      -    idle-thing\n"
                               "    0       9999     G      3      1     40      0      -      -    ffmpeg\n"
                               "    1       1234     G     30      1      -      -      -      -    Xorg\n"
                               "garbage line\n";
        const QHash<int, int> p = parseNvidiaPmon(out);
        // the same process on two cards: the sum, never above 100
        QCOMPARE(p.value(1234), 42);
        QCOMPARE(p.value(9999), 40);
        QVERIFY(!p.contains(5678));
        QVERIFY(!p.contains(0));
    }

    void pmonArgumentsAskForUtilisationEverySecond()
    {
        const QStringList a = nvidiaPmonArguments();
        QVERIFY(a.contains(QStringLiteral("pmon")));
        QVERIFY(a.contains(QStringLiteral("-s")));
    }

    void noReadingIsMinusOneNotZero()
    {
        QCOMPARE(combineGpu(-1.0, -1), -1.0);
        QCOMPARE(combineGpu(0.0, -1), 0.0);
        QCOMPARE(combineGpu(-1.0, 7), 7.0);
        QCOMPARE(combineGpu(20.0, 7), 20.0);
    }

    // KWin has a privilege of its own, so its descriptors are closed to the
    // user: a dash, not a 0 nobody measured
    void aProgramThatCannotBeReadShowsADash()
    {
        QCOMPARE(gpuWithoutFigure(true, false, true), -1.0);
        // two cards: NVIDIA's list says nothing of the other one
        QCOMPARE(gpuWithoutFigure(true, true, true), -1.0);
    }

    void aProgramThatWasLookedAtAndUsesNoCardShowsZero()
    {
        QCOMPARE(gpuWithoutFigure(true, false, false), 0.0);
        // NVIDIA's list covers every program, closed or not
        QCOMPARE(gpuWithoutFigure(false, true, true), 0.0);
        QCOMPARE(gpuWithoutFigure(false, false, false), -1.0);
        QCOMPARE(gpuWithoutFigure(false, false, true), -1.0);
    }

    void onlyClientsWithEnginesGiveFigures()
    {
        QVERIFY(hasEngineFigures({parseDrmFdinfo(amdFdinfo)}));
        QVERIFY(!hasEngineFigures({parseDrmFdinfo("drm-driver:\tnvidia-drm\ndrm-client-id:\t7\n")}));
        QVERIFY(!hasEngineFigures({}));
    }

    void closedDescriptorsAreToldFromNone()
    {
        QTemporaryDir root;
        QVERIFY(root.isValid());
        const QString open = root.path() + QStringLiteral("/42");
        const QString shut = root.path() + QStringLiteral("/43");
        QVERIFY(QDir().mkpath(open + QStringLiteral("/fd")));
        QVERIFY(QDir().mkpath(shut + QStringLiteral("/fd")));
        bool closed = true;
        QVERIFY(readDrmClients(open, &closed).isEmpty());
        QVERIFY(!closed);
        // the program ended meanwhile: gone is not closed
        QVERIFY(readDrmClients(root.path() + QStringLiteral("/44"), &closed).isEmpty());
        QVERIFY(!closed);
        if (::geteuid() == 0) {
            QSKIP("root may read every directory");
        }
        QVERIFY(QFile::setPermissions(shut + QStringLiteral("/fd"), QFileDevice::Permissions()));
        const bool none = readDrmClients(shut, &closed).isEmpty();
        // so that the temporary directory can be removed
        QFile::setPermissions(shut + QStringLiteral("/fd"), QFileDevice::ReadOwner | QFileDevice::WriteOwner | QFileDevice::ExeOwner);
        QVERIFY(none);
        QVERIFY(closed);
    }
};

QTEST_APPLESS_MAIN(TestGpuUsage)
#include "test_gpuusage.moc"
