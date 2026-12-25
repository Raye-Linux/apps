// SPDX-FileCopyrightText: 2026 Raye Linux
// SPDX-License-Identifier: GPL-3.0-or-later

// The menu bar: a row of MenuButton. F10 goes to its first word, Left and
// Right to the next one (with its menu, when one is open), Down or Enter
// opens a menu, and Alt with the first letter of a word opens that one.

import QtQuick
import QtQuick.Layouts
import org.raye.ui

RowLayout {
    id: bar

    readonly property var words: children.filter(c => c.openMenu !== undefined)
    // the letter of each word: its first one that no word before it has
    readonly property var letters: {
        const taken = []
        for (const word of words)
            taken.push(Array.from(word.text.toUpperCase()).find(l => l.trim() !== "" && !taken.includes(l)) ?? "")
        return taken
    }
    // where the keys were before F10
    property Item before: null

    spacing: Tokens.s1

    function start() {
        if (!words.some(w => w.activeFocus))
            before = Window.activeFocusItem
        words[0].forceActiveFocus(Qt.ShortcutFocusReason)
    }
    function leave() {
        if (before)
            before.forceActiveFocus(Qt.OtherFocusReason)
        before = null
    }
    function go(from, step, open) {
        const next = words[(words.indexOf(from) + step + words.length) % words.length]
        next.forceActiveFocus(Qt.TabFocusReason)
        if (open)
            next.openMenu(true)
    }

    Shortcut { sequence: "F10"; onActivated: bar.start() }
    Instantiator {
        model: bar.letters.length
        delegate: Shortcut {
            required property int index
            sequence: bar.letters[index] ? "Alt+" + bar.letters[index] : ""
            onActivated: {
                bar.start()
                bar.words[index].forceActiveFocus(Qt.ShortcutFocusReason)
                bar.words[index].openMenu(true)
            }
        }
    }
}
