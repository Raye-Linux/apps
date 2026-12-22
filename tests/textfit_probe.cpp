// SPDX-License-Identifier: GPL-3.0-or-later
// Preloaded into an app by test_textfit.py: runs the script in RAYE_PROBE
// and reports the text that does not fit its window.
#include <QCoreApplication>
#include <QFile>
#include <QGuiApplication>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQmlExpression>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTimer>
#include <cstdio>

static QStringList lines;

struct Found { QQuickItem *item; QRectF rect; QString text; };

static void walk(QQuickItem *item, QList<QQuickItem *> &out)
{
    if (!item->isVisible() || item->opacity() < 0.05)
        return;
    out << item;
    const auto kids = item->childItems();
    for (auto *k : kids)
        walk(k, out);
}

static QString where(QQuickItem *item)
{
    QStringList chain;
    for (auto *p = item; p && chain.size() < 6; p = p->parentItem()) {
        QString n = QString::fromLatin1(p->metaObject()->className()).section(QStringLiteral("_QML"), 0, 0);
        chain << n;
    }
    return chain.join(u'<');
}

static void check(const QString &label)
{
    const auto windows = QGuiApplication::allWindows();
    for (auto *w : windows) {
        auto *win = qobject_cast<QQuickWindow *>(w);
        if (!win || !win->isVisible())
            continue;
        QList<QQuickItem *> all;
        walk(win->contentItem(), all);
        QList<Found> texts;
        for (auto *t : all) {
            const bool isText = t->inherits("QQuickText");
            const bool isInput = t->inherits("QQuickTextInput");
            if (!isText && !isInput)
                continue;
            const QString s = t->property("text").toString();
            if (s.trimmed().isEmpty() || t->property("color").value<QColor>().alpha() == 0)
                continue;
            const qreal wd = t->width(), ht = t->height();
            const qreal cw = t->property("contentWidth").toReal(), ch = t->property("contentHeight").toReal();
            QStringList flags;
            if (isText && t->property("truncated").toBool())
                flags << QStringLiteral("TRUNC");
            if (cw > wd + 1.5)
                flags << QStringLiteral("OVERW");
            if (ch > ht + 2.5)
                flags << QStringLiteral("OVERH");
            const int ha = t->property("effectiveHorizontalAlignment").toInt();
            qreal x = 0;
            if (ha == Qt::AlignRight)
                x = wd - cw;
            else if (ha == Qt::AlignHCenter)
                x = (wd - cw) / 2;
            const QRectF rect = t->mapRectToScene(QRectF(x, 0, cw, qMin(ch, qMax(ht, 1.0))));
            if (rect.right() > win->width() + 1 || rect.left() < -1)
                flags << QStringLiteral("OFFWIN");
            bool clippedY = false;
            for (auto *p = t->parentItem(); p; p = p->parentItem()) {
                if (p->width() <= 0)
                    continue;
                const QRectF pr = p->mapRectToScene(QRectF(0, 0, p->width(), p->height()));
                if (p->clip()) {
                    if (rect.right() > pr.right() + 1.5 || rect.left() < pr.left() - 1.5)
                        flags << QStringLiteral("CLIPPED");
                    if (!pr.intersects(rect))
                        clippedY = true;
                    break;
                }
            }
            // wider than the button, chip or card it sits on
            for (auto *p = t->parentItem(); p && p != win->contentItem(); p = p->parentItem()) {
                const bool box = p->inherits("QQuickRectangle") || p->inherits("QQuickAbstractButton") || p->inherits("QQuickControl");
                if (!box || p->width() <= 0)
                    continue;
                const QRectF pr = p->mapRectToScene(QRectF(0, 0, p->width(), p->height()));
                if (rect.right() > pr.right() + 1.5 || rect.left() < pr.left() - 1.5)
                    flags << QStringLiteral("SPILL");
                break;
            }
            const QString shown = QString(s).replace(u'\n', u' ').left(90);
            if (!flags.isEmpty())
                printf("FLAG %s | %s | w=%.0f cw=%.0f h=%.0f ch=%.0f at %.0f,%.0f | %s | %s\n", qPrintable(label),
                       qPrintable(flags.join(u',')), wd, cw, ht, ch, rect.x(), rect.y(), qPrintable(shown), qPrintable(where(t)));
            if (!clippedY && cw > 0)
                texts << Found{t, rect, shown};
        }
        for (int i = 0; i < texts.size(); ++i) {
            for (int j = i + 1; j < texts.size(); ++j) {
                const QRectF x = texts[i].rect.intersected(texts[j].rect);
                if (x.width() > 3 && x.height() > 4)
                    printf("OVERLAP %s | %s || %s | %.0fx%.0f at %.0f,%.0f\n", qPrintable(label), qPrintable(texts[i].text),
                           qPrintable(texts[j].text), x.width(), x.height(), x.x(), x.y());
            }
        }
    }
    fflush(stdout);
}

static QQuickWindow *mainWindow()
{
    const auto windows = QGuiApplication::topLevelWindows();
    for (auto *w : windows)
        if (auto *win = qobject_cast<QQuickWindow *>(w); win && win->isVisible() && qmlContext(win))
            return win;
    return nullptr;
}

static void step()
{
    if (lines.isEmpty()) {
        QCoreApplication::exit(0);
        return;
    }
    const QString line = lines.takeFirst().trimmed();
    const QString cmd = line.section(u' ', 0, 0), arg = line.section(u' ', 1);
    int delay = 50;
    auto *win = mainWindow();
    if (cmd == u"wait") {
        delay = arg.toInt();
    } else if (cmd == u"quit") {
        fflush(stdout);
        _exit(0);
    } else if (!win) {
        printf("NOWINDOW %s\n", qPrintable(line));
    } else if (cmd == u"size") {
        win->showNormal();
        const int w = arg.section(u' ', 0, 0).toInt(), h = arg.section(u' ', 1, 1).toInt();
        win->resize(w > 0 ? w : win->minimumWidth(), h > 0 ? h : win->minimumHeight());
        printf("SIZE %dx%d (minimum %dx%d)\n", win->width(), win->height(), win->minimumWidth(), win->minimumHeight());
        delay = 400;
    } else if (cmd == u"eval") {
        QQmlExpression e(qmlContext(win), win, arg);
        e.evaluate();
        if (e.hasError())
            printf("EVALERR %s: %s\n", qPrintable(arg), qPrintable(e.error().toString()));
        delay = 200;
    } else if (cmd == u"check") {
        // a list that just changed places its rows when the next frame is drawn
        win->grabWindow();
        check(arg);
    }
    QTimer::singleShot(delay, qApp, step);
}

static void start()
{
    QFile f(qEnvironmentVariable("RAYE_PROBE"));
    if (!f.open(QIODevice::ReadOnly))
        return;
    lines = QString::fromUtf8(f.readAll()).split(u'\n', Qt::SkipEmptyParts);
    qunsetenv("RAYE_PROBE");
    QTimer::singleShot(1500, qApp, step);
}
Q_COREAPP_STARTUP_FUNCTION(start)
