// SPDX-FileCopyrightText: 2026 Raye Linux
// SPDX-License-Identifier: GPL-3.0-or-later

// The headings over a list. They end where the rows end; in a look with
// column faces the face goes on to the edge of the list.

import QtQuick
import QtQuick.Layouts
import org.raye.ui

Item {
    default property alias cells: row.data
    // the room the rows leave for the scroll bar
    property int endGap: 0

    implicitHeight: row.implicitHeight

    Loader {
        anchors.fill: parent
        active: Tokens.columnFace !== null
        sourceComponent: ColumnFace { line: false }
    }
    RowLayout {
        id: row
        anchors.fill: parent
        anchors.rightMargin: parent.endGap
        spacing: 0
    }
}
