// SPDX-FileCopyrightText: 2026 Raye Linux
// SPDX-License-Identifier: GPL-3.0-or-later

// The Task Manager's window: the search box along the top, the
// navigation pane on the left, and one page at a time. In the Windows 10
// look (Tokens.windows10, rayeshellrc [Appearance] Look) the pages are
// tabs along the top instead, in that layout's order, with App history.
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
    minimumWidth: 720
    minimumHeight: 480
    title: i18n("Task Manager")
    visible: true
    // a screen too small for the page: the window opens maximized
    Component.onCompleted: {
        if (width > Screen.desktopAvailableWidth * 0.9 || height > Screen.desktopAvailableHeight * 0.9)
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
    // the tabs of the Windows 10 look, in its order
    readonly property var tabOrder: [root.processesPage, root.performancePage, root.appHistoryPage, root.startupPage,
                                     root.usersPage, root.detailsPage, root.servicesPage]
    readonly property string appHistoryTitle: i18nc("@title:tab", "App history")
    property int page: Math.max(0, Math.min(prefs.startPage, pages.length))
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
    }

    ProcessModel {
        id: processes
        active: root.shown && prefs.speed !== "paused"
        intervalMs: root.interval
        listed: root.page === 4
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

        // the tabs of the Windows 10 look
        Item {
            visible: Tokens.windows10
            Layout.fillWidth: true
            Layout.preferredHeight: Tokens.sizeControlHeight

            Row {
                id: tabBar
                visible: Tokens.windows10
                anchors.left: parent.left
                anchors.leftMargin: Tokens.s3
                anchors.bottom: parent.bottom
                spacing: 0

                Repeater {
                    model: root.tabOrder
                    delegate: TabButton {
                        required property int modelData
                        text: modelData === root.appHistoryPage ? root.appHistoryTitle : root.pages[modelData].text
                        selected: root.page === modelData
                        onClicked: root.page = modelData
                    }
                }
                TabButton {
                    text: i18nc("@title:tab", "Settings")
                    selected: root.page === root.settingsPage
                    onClicked: root.page = root.settingsPage
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            // the navigation pane
            ColumnLayout {
                visible: !Tokens.windows10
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
                    anchors.margins: Tokens.s6
                    anchors.rightMargin: Tokens.s5
                    currentIndex: root.page

                    ProcessesPage {
                        model: processes
                        performance: performanceModel
                        search: root.page === 0 ? searchBox.text : ""
                        onRunTaskRequested: runSheet.open()
                        onDetailsRequested: (pid) => { root.page = 4; detailsPage.item.reveal(pid) }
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
    }

    // a tab of the Windows 10 look: flat, the chosen one on the page's
    // layer with a line around it and an accent mark along its top
    component TabButton: QQC2.AbstractButton {
        id: tab
        property bool selected: false
        implicitWidth: label.implicitWidth + 2 * Tokens.s5
        implicitHeight: Tokens.sizeControlHeight
        hoverEnabled: true
        focusPolicy: Qt.StrongFocus
        Accessible.role: Accessible.PageTab
        Accessible.name: text
        Accessible.selected: selected
        background: Rectangle {
            color: tab.selected ? Tokens.bgLayer : tab.hovered ? Tokens.fillSubtleHover : "transparent"
            border.width: tab.selected ? 1 : 0
            border.color: Tokens.strokeCard
            Rectangle {
                visible: tab.selected
                width: parent.width
                height: 2
                color: Tokens.accent
            }
        }
        contentItem: Text {
            id: label
            text: tab.text
            font: Tokens.body
            color: tab.selected ? Tokens.textPrimary : Tokens.textSecondary
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }

    RunTaskSheet {
        id: runSheet
        parent: root.contentItem
        model: processes
    }
}
