// SPDX-FileCopyrightText: 2026 Raye Linux
// SPDX-License-Identifier: GPL-3.0-or-later

// The Task Manager's window: the search box along the top, the
// navigation pane on the left, and one page at a time. In a look with
// Tokens.tabsOnTop (rayeshellrc [Appearance] Look) the pages are tabs
// along the top instead, with App history in the Windows 10 one, and one
// with Tokens.statusHeight has a line of totals at the bottom. The Windows 10
// one also has "Fewer details": a small window with the open apps by name.
//
// App history shows the CPU time of the apps open now, since each one
// started: Linux keeps no per-app total across sessions, so the page says
// so rather than showing a month of figures it does not have.
//
// Every colour, radius, spacing and duration comes from Tokens, so the
// window follows the user's accent and the Night/Day scheme with no
// colour of its own.

import QtCore
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.Window
import org.raye.ui
import org.raye.taskmanager

MicaWindow {
    id: root

    width: 1100
    height: 720
    minimumWidth: compact ? 360 : 720
    minimumHeight: compact ? 320 : 480
    title: i18n("Task Manager")
    visible: true
    // a screen too small for the page: the window opens maximized
    Component.onCompleted: {
        ready = true
        if (compact)
            resize()
        else if (width > Screen.desktopAvailableWidth * 0.9 || height > Screen.desktopAvailableHeight * 0.9)
            showMaximized()
    }

    readonly property var pages: [
        { glyph: "processes", text: i18nc("@title:tab", "Processes") },
        { glyph: "performance", text: i18nc("@title:tab", "Performance") },
        { glyph: "startup", text: i18nc("@title:tab", "Startup apps") },
        { glyph: "users", text: i18nc("@title:tab", "Users") },
        { glyph: "details", text: i18nc("@title:tab", "Details") },
        { glyph: "services", text: i18nc("@title:tab", "Services") },
    ]
    // the pane folds to its icons in a narrow window, as in Windows
    readonly property bool wide: width >= 900
    readonly property bool paneOpen: wide && prefs.navOpen
    readonly property int processesPage: 0
    readonly property int performancePage: 1
    readonly property int startupPage: 2
    readonly property int usersPage: 3
    readonly property int detailsPage: 4
    readonly property int servicesPage: 5
    readonly property int settingsPage: pages.length
    readonly property int appHistoryPage: settingsPage + 1
    // the tabs of the looks that have them, in the Windows 10 order; App
    // history is in that look only
    readonly property var tabOrder: [root.processesPage, root.performancePage, root.appHistoryPage, root.startupPage,
                                     root.usersPage, root.detailsPage, root.servicesPage, root.settingsPage]
                                    .filter(page => page !== root.appHistoryPage || Tokens.windows10)
    function titleOf(page) {
        return page === root.settingsPage ? i18nc("@title:tab", "Settings")
             : page === root.appHistoryPage ? root.appHistoryTitle : root.pages[page].text
    }
    readonly property string appHistoryTitle: i18nc("@title:tab", "App history")
    property int page: Math.max(0, Math.min(prefs.startPage, pages.length))
    // the small window with the open apps alone
    readonly property bool compact: Tokens.windows10 && prefs.fewerDetails
    property size fullSize: Qt.size(1100, 720)
    property bool wasMaximized: false
    function resize() {
        if (compact) {
            wasMaximized = visibility === Window.Maximized
            if (wasMaximized)
                showNormal()
            else
                fullSize = Qt.size(width, height)
            root.page = root.processesPage
            width = 400
            height = 460
        } else if (wasMaximized) {
            showMaximized()
        } else {
            // shown anew: the window manager finds it a place on the screen,
            // where growing from the small one would run off the edge
            hide()
            width = fullSize.width
            height = fullSize.height
            Qt.callLater(show)
        }
    }
    property bool ready: false
    onCompactChanged: if (ready) resize()
    readonly property bool shown: root.visibility !== Window.Minimized && root.visibility !== Window.Hidden
    // the window's update speed: 1, 2 or 4 seconds, or none
    readonly property int interval: prefs.speed === "high" ? 500 : prefs.speed === "low" ? 4000 : 1000

    Settings {
        id: prefs
        category: "TaskManager"
        property int startPage: 0
        property string speed: "normal"
        property bool navOpen: true
        property bool perCore: false
        property bool fewerDetails: false
    }

    ProcessModel {
        id: processes
        active: root.shown && prefs.speed !== "paused"
        intervalMs: root.interval
        listed: root.page === 4
    }

    readonly property real memoryPercent: {
        const memory = performanceModel.memory
        return memory.total > 0 ? memory.inUse * 100 / memory.total : 0
    }

    PerformanceModel {
        id: performanceModel
        active: root.shown && prefs.speed !== "paused"
    }

    Shortcut {
        sequences: [StandardKey.Find]
        onActivated: searchBox.forceActiveFocus()
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // the search box, centred as in Windows 11
        Item {
            visible: !root.compact
            Layout.fillWidth: true
            Layout.preferredHeight: Tokens.sizeTitlebar + Tokens.s4

            SearchField {
                id: searchBox
                anchors.centerIn: parent
                width: Math.min(420, parent.width - 2 * Tokens.s8)
                visible: root.page !== 1 && root.page !== 3 && root.page !== root.settingsPage
                         && root.page !== root.appHistoryPage
                placeholderText: i18nc("@info:placeholder", "Type a name or a process number to search")
            }
        }

        // the pages as tabs, in the looks that have them
        TabStrip {
            id: tabBar
            visible: Tokens.tabsOnTop && !root.compact
            Layout.fillWidth: true
            Layout.leftMargin: Tokens.s3
            Layout.rightMargin: Tokens.s3
            titles: Tokens.tabsOnTop ? root.tabOrder.map(page => root.titleOf(page)) : []
            current: root.tabOrder.indexOf(root.page)
            onChosen: index => root.page = root.tabOrder[index]
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            // the navigation pane
            ColumnLayout {
                visible: !Tokens.tabsOnTop
                Layout.fillHeight: true
                Layout.fillWidth: false
                Layout.preferredWidth: root.paneOpen ? 252 : 48 + Tokens.s2
                Layout.leftMargin: Tokens.s1
                Layout.bottomMargin: Tokens.s3
                spacing: Tokens.s1

                Behavior on Layout.preferredWidth {
                    NumberAnimation { duration: Tokens.durationNormal; easing.type: Tokens.easingNormal }
                }

                NavButton {
                    Layout.preferredWidth: 40
                    glyph: "menu"
                    expanded: false
                    enabled: root.wide
                    text: root.paneOpen ? i18nc("@action:button", "Close navigation") : i18nc("@action:button", "Open navigation")
                    onClicked: prefs.navOpen = !prefs.navOpen
                }

                Repeater {
                    model: root.pages
                    delegate: NavButton {
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        Layout.rightMargin: Tokens.s2
                        glyph: modelData.glyph
                        text: modelData.text
                        expanded: root.paneOpen
                        selected: root.page === index
                        onClicked: root.page = index
                    }
                }

                Item { Layout.fillHeight: true }

                NavButton {
                    Layout.fillWidth: true
                    Layout.rightMargin: Tokens.s2
                    glyph: "settings"
                    text: i18nc("@title:tab", "Settings")
                    expanded: root.paneOpen
                    selected: root.page === root.settingsPage
                    onClicked: root.page = root.settingsPage
                }
            }

            // the page, on its layer
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                topLeftRadius: Tokens.radiusOverlay
                color: Tokens.bgLayer
                border.width: 1
                border.color: Tokens.strokeCard

                // Processes is kept: it is the start page and holds the
                // groups opened and the sort. The others are made when shown
                // and let go when left; what they show lives in the models.
                StackLayout {
                    anchors.fill: parent
                    anchors.margins: root.compact ? 0 : Tokens.s6
                    anchors.rightMargin: root.compact ? 0 : Tokens.s5
                    currentIndex: root.page

                    ProcessesPage {
                        id: processesView
                        compact: root.compact
                        model: processes
                        performance: performanceModel
                        search: root.page === 0 ? searchBox.text : ""
                        onRunTaskRequested: runSheet.open()
                        onDetailsRequested: (pid) => { prefs.fewerDetails = false; root.page = 4; detailsPage.item.reveal(pid) }
                    }
                    Loader {
                        active: root.page === 1
                        sourceComponent: PerformancePage {
                            performance: performanceModel
                            processCount: processes.totalCount
                            perCore: prefs.perCore
                            onPerCoreToggled: (on) => prefs.perCore = on
                            onRunTaskRequested: runSheet.open()
                        }
                    }
                    Loader {
                        active: root.page === 2
                        sourceComponent: StartupPage {
                            active: root.shown
                            search: searchBox.text
                        }
                    }
                    Loader {
                        active: root.page === 3
                        sourceComponent: UsersPage {
                            model: processes
                        }
                    }
                    Loader {
                        id: detailsPage
                        active: root.page === 4
                        sourceComponent: DetailsPage {
                            model: processes
                            search: searchBox.text
                            onRunTaskRequested: runSheet.open()
                        }
                    }
                    Loader {
                        active: root.page === 5
                        sourceComponent: ServicesPage {
                            active: root.shown
                            search: searchBox.text
                        }
                    }
                    Loader {
                        active: root.page === 6
                        sourceComponent: SettingsPage {
                            pages: root.pages
                            startPage: prefs.startPage
                            speed: prefs.speed
                            onStartPageChosen: (index) => prefs.startPage = index
                            onSpeedChosen: (value) => prefs.speed = value
                        }
                    }
                    Loader {
                        active: root.page === root.appHistoryPage
                        sourceComponent: AppHistoryPage {
                            model: processes
                            title: root.appHistoryTitle
                        }
                    }
                }
            }
        }

        // the switch between the two sizes, in the Windows 10 look
        Loader {
            active: Tokens.windows10
            visible: active
            Layout.fillWidth: true
            sourceComponent: DetailsBar {
                compact: root.compact
                canEnd: processesView.currentPid > 0
                onToggled: prefs.fewerDetails = !prefs.fewerDetails
                onEndRequested: processesView.endTask(false)
            }
        }

        // the totals, in the looks that have a line at the bottom
        StatusLine {
            Layout.fillWidth: true
            facts: visible ? [
                i18nc("@info:status a count", "Processes: %1", Fmt.number(processes.totalCount, 0)),
                i18nc("@info:status a share of the processor", "CPU usage: %1", Fmt.percent(performanceModel.cpuPercent)),
                i18nc("@info:status a share of the memory", "Memory in use: %1", Fmt.percent(root.memoryPercent)),
            ] : []
        }
    }

    RunTaskSheet {
        id: runSheet
        parent: root.contentItem
        model: processes
    }
}
