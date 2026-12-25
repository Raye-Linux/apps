// SPDX-FileCopyrightText: 2026 Raye Linux
// SPDX-License-Identifier: GPL-3.0-or-later

// The bottom of the window in the Windows 10 look: "Fewer details" goes to
// a small window with the open apps alone, "More details" comes back. The
// small one has End task here.

import QtQuick
import QtQuick.Layouts
import org.raye.ui

Rectangle {
    id: bar

    property bool compact: false
    property bool canEnd: false

    signal toggled()
    signal endRequested()

    implicitHeight: row.implicitHeight + 2 * Tokens.s2
    color: Tokens.bgLayer

    Rectangle { width: parent.width; height: 1; color: Tokens.strokeDivider }

    RowLayout {
        id: row
        anchors.fill: parent
        anchors.margins: Tokens.s2

        CommandButton {
            glyph: bar.compact ? "chevronDown" : "chevronUp"
            text: bar.compact ? i18nc("@action:button show the full window", "More details")
                              : i18nc("@action:button show the open apps alone, in a small window", "Fewer details")
            onClicked: bar.toggled()
        }
        Item { Layout.fillWidth: true }
        AccentButton {
            visible: bar.compact
            accent: false
            enabled: bar.canEnd
            text: i18nc("@action:button ask a process to close", "End task")
            onClicked: bar.endRequested()
        }
    }
}
