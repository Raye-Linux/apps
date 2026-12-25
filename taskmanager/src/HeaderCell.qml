// SPDX-FileCopyrightText: 2026 Raye Linux
// SPDX-License-Identifier: GPL-3.0-or-later

// A column heading. Pressing it sorts by the column, and pressing it
// again turns the order round. total, when set, is the machine's figure
// drawn above the word, as Windows does on the Processes page.

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.raye.ui

QQC2.AbstractButton {
    id: cell

    property string column
    property string sortColumn
    property bool sortDescending
    property string total
    property bool alignRight: true
    property bool busy: false // the total is high: drawn in the caution colour

    signal sortRequested(string column, bool descending)

    readonly property bool sorted: column !== "" && sortColumn === column
    // a look with a line at the bottom of the window has the totals there
    readonly property bool totalShown: total !== "" && Tokens.statusHeight === 0
    readonly property var face: background.face
    implicitHeight: face ? Math.max(Tokens.sizeControlCompact, implicitContentHeight + Tokens.s3)
                         : Tokens.sizeListItem + (totalShown ? Tokens.s5 : 0)
    hoverEnabled: true
    Accessible.name: text

    onClicked: {
        // figures read best biggest first; names in the alphabet's order
        const first = column !== "name" && column !== "user"
        sortRequested(column, sorted ? !sortDescending : first)
    }

    // inside the cell: the edge of the list is right beside it
    FocusRing { anchors.margins: 0; radius: 0 }

    background: ColumnFace { hovered: cell.hovered && cell.enabled; pressed: cell.pressed }

    contentItem: ColumnLayout {
        spacing: 0
        QQC2.Label {
            Layout.fillWidth: true
            visible: cell.totalShown
            horizontalAlignment: cell.alignRight ? Text.AlignRight : Text.AlignLeft
            text: cell.total
            color: cell.busy ? Tokens.statusCaution : Tokens.textPrimary
            font: Tokens.bodyStrong
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.s1
            Item { Layout.fillWidth: cell.alignRight }
            QQC2.Label {
                Layout.fillWidth: !cell.alignRight
                elide: Text.ElideRight
                text: cell.text
                color: cell.face ? cell.face.text : cell.sorted ? Tokens.textPrimary : Tokens.textSecondary
                font: Tokens.caption
            }
            Glyph {
                Layout.preferredWidth: 12
                Layout.preferredHeight: 12
                visible: cell.sorted
                kind: cell.sortDescending ? "sortDown" : "sortUp"
                color: Tokens.textSecondary
            }
        }
    }
    leftPadding: Tokens.s3
    rightPadding: Tokens.s3
}
