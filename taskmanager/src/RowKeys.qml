// SPDX-FileCopyrightText: 2026 Raye Linux
// SPDX-License-Identifier: GPL-3.0-or-later

// The arrow keys of a page's list: Up, Down, Page Up, Page Down, Home and
// End choose another row, bring it into view and say its name to a screen
// reader. The page says which rows can be chosen and what choosing does.
//
//   RowKeys { id: keys; view: list; isChosen: row => ...; choose: row => ... }
//   Keys.onPressed: event => keys.press(event)      (in the list)

import QtQuick

QtObject {
    id: keys

    required property ListView view
    // whether a row is the chosen one, whether it can be, and what a row says
    required property var isChosen
    required property var choose
    property var canChoose: row => true
    property var says: row => row.name

    // the chosen row shows a line around it: the list has the keys, and the
    // mouse was not the last thing used on it
    readonly property bool shown: view.activeFocus && !mouseLast
    property bool mouseLast: false
    property int last: -1

    // the page calls it after a press on a row
    function byMouse() {
        mouseLast = true
        view.forceActiveFocus(Qt.MouseFocusReason)
        last = chosenIndex()
    }

    // Tab into a list where nothing is chosen: its first row
    readonly property Connections focused: Connections {
        target: keys.view
        function onActiveFocusChanged() {
            if (keys.view.activeFocus && !keys.mouseLast && keys.chosenIndex() < 0)
                keys.goTo(0, 1)
        }
    }

    // The chosen row now. Looked for each time: a new reading moves the rows,
    // and the list hands its delegates to other rows.
    function chosenIndex() {
        for (const row of view.contentItem.children)
            if (row.visible && row.ListView.view === view && isChosen(row))
                return view.indexAt(1, row.y + 1)
        return Math.min(last, view.count - 1)
    }

    function goTo(index, step) {
        for (let i = index; i >= 0 && i < view.count; i += step) {
            view.positionViewAtIndex(i, ListView.Contain)
            const row = view.itemAtIndex(i)
            if (!row || row.height === 0 || !canChoose(row))
                continue
            choose(row)
            last = i
            view.Accessible.announce(says(row))
            return true
        }
        return false
    }

    function press(event) {
        mouseLast = false
        const at = chosenIndex()
        const first = view.itemAtIndex(Math.max(0, at))
        const page = Math.max(1, Math.floor(view.height / Math.max(1, first ? first.height : 32)) - 1)
        const last = view.count - 1
        switch (event.key) {
        case Qt.Key_Down: goTo(at < 0 ? 0 : at + 1, 1); break
        case Qt.Key_Up: goTo(at < 0 ? 0 : at - 1, at < 0 ? 1 : -1); break
        case Qt.Key_PageDown: if (last >= 0) goTo(Math.min(last, at + page), at + page > last ? -1 : 1); break
        case Qt.Key_PageUp: goTo(Math.max(0, at - page), 1); break
        case Qt.Key_Home: goTo(0, 1); break
        case Qt.Key_End: goTo(last, -1); break
        default: return
        }
        event.accepted = true
    }
}
