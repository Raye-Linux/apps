// SPDX-FileCopyrightText: 2026 Raye Linux
// SPDX-License-Identifier: GPL-3.0-or-later

// The whole window by keyboard: the tree, the values and the menus. It
// needs org.raye.ui (raye-style); without it the test is skipped.

#include "registry.h"

#include <KLocalizedContext>
#include <KLocalizedString>

#include <QAbstractItemModel>
#include <QFile>
#include <QQmlApplicationEngine>
#include <QQmlComponent>
#include <QQmlContext>
#include <QQmlExpression>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTemporaryDir>
#include <QTest>

#include <memory>

class TestWindowKeys : public QObject
{
    Q_OBJECT

private Q_SLOTS:
    void initTestCase();
    void tree();
    void values();
    void menus();
    void contextMenu();

private:
    void key(Qt::Key key, Qt::KeyboardModifiers modifiers = Qt::NoModifier)
    {
        QTest::keyClick(m_window, key, modifiers);
        QCoreApplication::processEvents();
    }
    QVariant eval(const QString &code)
    {
        QQmlExpression expression(qmlContext(m_window), m_window, code);
        const QVariant result = expression.evaluate();
        if (expression.hasError())
            qWarning() << expression.error().toString();
        return result;
    }

    QTemporaryDir m_home;
    std::unique_ptr<QQmlApplicationEngine> m_engine;
    QQuickWindow *m_window = nullptr;
};

void TestWindowKeys::initTestCase()
{
    QFile rc(m_home.filePath("testrc"));
    QVERIFY(rc.open(QIODevice::WriteOnly));
    rc.write("[Group]\nFirst=one\nSecond=2\nThird=true\n");
    rc.close();
    qputenv("XDG_CONFIG_HOME", m_home.path().toLocal8Bit());

    m_engine = std::make_unique<QQmlApplicationEngine>();
    QQmlComponent probe(m_engine.get());
    probe.setData("import org.raye.ui\nimport QtQuick\nItem { property var face: RowFace {} }", QUrl());
    if (probe.isError())
        QSKIP("org.raye.ui is not installed");

    KLocalizedString::setApplicationDomain("raye-regedit");
    qmlRegisterType<Registry>("org.raye.regedit", 1, 0, "Registry");
    m_engine->rootContext()->setContextObject(new KLocalizedContext(m_engine.get()));
    m_engine->load(QUrl::fromLocalFile(QStringLiteral(SRC_DIR "/Main.qml")));
    QVERIFY(!m_engine->rootObjects().isEmpty());
    m_window = qobject_cast<QQuickWindow *>(m_engine->rootObjects().constFirst());
    QVERIFY(m_window);
    m_window->requestActivate();
    QVERIFY(QTest::qWaitForWindowActive(m_window));
}

void TestWindowKeys::tree()
{
    QVERIFY2(eval("tree.activeFocus").toBool(), qPrintable(QDebug::toString(m_window->activeFocusItem())));
    const QString start = eval("reg.currentPath").toString();
    key(Qt::Key_Down);
    key(Qt::Key_Down);
    const int row = eval("tree.currentRow").toInt();
    QVERIFY(row > 0);
    QVERIFY(eval("reg.currentPath").toString() != start);
    key(Qt::Key_Up);
    QCOMPARE(eval("tree.currentRow").toInt(), row - 1);

    // Right opens a closed key, Left closes it
    key(Qt::Key_End);
    key(Qt::Key_Home);
    QCOMPARE(eval("tree.currentRow").toInt(), 0);
    const int rows = eval("tree.rows").toInt();
    key(Qt::Key_Left);
    QTRY_COMPARE(eval("tree.rows").toInt(), 1);
    key(Qt::Key_Right);
    QTRY_VERIFY(eval("tree.rows").toInt() > 1);
    QVERIFY(eval("tree.rows").toInt() <= rows);
}

void TestWindowKeys::values()
{
    const QString path = eval("(function() { reg.find('Second', false, true, false, true); return reg.currentPath })()").toString();
    QVERIFY2(path.contains("Group"), qPrintable(path));
    QCOMPARE(eval("root.selectedValue").toString(), "Second");
    eval("tree.forceActiveFocus()");
    key(Qt::Key_Tab);
    QVERIFY(eval("values.activeFocus").toBool());
    key(Qt::Key_Down);
    QCOMPARE(eval("root.selectedValue").toString(), "Third");
    key(Qt::Key_Down);
    QCOMPARE(eval("root.selectedValue").toString(), "Third");
    key(Qt::Key_Home);
    QCOMPARE(eval("root.selectedValue").toString(), "First");
    key(Qt::Key_End);
    QCOMPARE(eval("root.selectedValue").toString(), "Third");
    key(Qt::Key_Backtab, Qt::ShiftModifier);
    QVERIFY(eval("tree.activeFocus").toBool());
    QCOMPARE(eval("reg.currentPath").toString(), path);

    key(Qt::Key_Tab);
    key(Qt::Key_Return);
    QTRY_VERIFY(eval("editSheet.opened").toBool());
    key(Qt::Key_Escape);
    QTRY_VERIFY(!eval("editSheet.visible").toBool());
}

void TestWindowKeys::menus()
{
    const auto word = [this] { return m_window->activeFocusItem()->property("text").toString(); };
    eval("tree.forceActiveFocus()");
    key(Qt::Key_F10);
    QCOMPARE(word(), "File");
    key(Qt::Key_Right);
    QCOMPARE(word(), "Edit");
    key(Qt::Key_Left);
    key(Qt::Key_Left);
    QCOMPARE(word(), "Help");
    key(Qt::Key_Escape);
    QVERIFY(eval("tree.activeFocus").toBool());

    // Alt and the letter opens; Right goes to the next menu, Esc back
    key(Qt::Key_V, Qt::AltModifier);
    QTRY_COMPARE(word(), "Address bar");
    key(Qt::Key_Down);
    QCOMPARE(word(), "Refresh");
    key(Qt::Key_Down);
    QCOMPARE(word(), "Address bar");
    key(Qt::Key_Right);
    QTRY_COMPARE(word(), "Add to Favorites…");
    key(Qt::Key_Left);
    QTRY_COMPARE(word(), "Address bar");

    // Enter takes the choice, and the keys go back to where they were
    QVERIFY(eval("addressRow.visible").toBool());
    key(Qt::Key_Return);
    QTRY_VERIFY(!eval("addressRow.visible").toBool());
    QTRY_VERIFY(eval("tree.activeFocus").toBool());
    eval("addressRow.visible = true");
}

void TestWindowKeys::contextMenu()
{
    eval("tree.forceActiveFocus()");
    key(Qt::Key_Menu);
    QTRY_VERIFY(eval("keyMenu.opened").toBool());
    key(Qt::Key_Escape);
    QTRY_VERIFY(!eval("keyMenu.visible").toBool());
    QTRY_VERIFY(eval("tree.activeFocus").toBool());
}

QTEST_MAIN(TestWindowKeys)
#include "test_windowkeys.moc"
