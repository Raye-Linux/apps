// SPDX-FileCopyrightText: 2026 Raye Linux
// SPDX-License-Identifier: GPL-3.0-or-later

// App history, a tab of the Windows 10 look: the CPU time each app open
// now has used since it started, every process of it added up, the
// biggest first. Linux keeps no total for an app once it is closed, so
// the page says what it counts instead of showing an empty month.

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.raye.ui
import org.raye.taskmanager

Item {
    id: page

    required property ProcessModel model
    property string title
    readonly property int figureWidth: 140

    ProcessGroupsModel {
        id: groups
        source: page.model
        sortColumn: "cputime"
        sortDescending: true
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Tokens.s3

        QQC2.Label {
            Layout.preferredHeight: Tokens.sizeControlHeight
            verticalAlignment: Text.AlignVCenter
            text: page.title
            color: Tokens.textPrimary
            font: Tokens.subtitle
        }
        QQC2.Label {
            objectName: "appHistoryNote"
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: i18nc("@info", "CPU time used by the apps open now, since each one started. Linux keeps no history for apps that are closed.")
            color: Tokens.textSecondary
            font: Tokens.caption
        }

        Card {
            Layout.fillWidth: true
            Layout.fillHeight: true
            padding: 0

            ColumnLayout {
                anchors.fill: parent
                spacing: 0
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    HeaderCell { Layout.fillWidth: true; alignRight: false; enabled: false; text: i18nc("@title:column", "Name") }
                    HeaderCell { Layout.preferredWidth: page.figureWidth; enabled: false; text: i18nc("@title:column processor time used", "CPU time") }
                }
                Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Tokens.strokeDivider }

                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: page.visible ? groups : null
                    delegate: Item {
                        id: row
                        required property string kind
                        required property string name
                        required property string icon
                        required property real cpuTime
                        readonly property bool shown: kind === "app"
                        width: ListView.view.width
                        height: shown ? 8 + Tokens.listRowHeight : 0
                        visible: shown
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Tokens.s4
                            spacing: Tokens.s3
                            Kirigami.Icon {
                                Layout.preferredWidth: 20
                                Layout.preferredHeight: 20
                                source: row.icon !== "" ? row.icon : "application-x-executable"
                            }
                            QQC2.Label {
                                Layout.fillWidth: true
                                text: row.name
                                elide: Text.ElideRight
                                color: Tokens.textPrimary
                                font: Tokens.body
                            }
                            QQC2.Label {
                                Layout.preferredWidth: page.figureWidth
                                Layout.rightMargin: Tokens.s4
                                horizontalAlignment: Text.AlignRight
                                text: Fmt.uptime(row.cpuTime)
                                color: Tokens.textPrimary
                                font: Tokens.body
                            }
                        }
                    }
                }
            }
        }
    }
}
