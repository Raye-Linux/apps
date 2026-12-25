// SPDX-FileCopyrightText: 2026 Raye Linux
// SPDX-License-Identifier: GPL-3.0-or-later

// One word of the menu bar (MenuRow); opens its menu under itself.

import QtQuick
import QtQuick.Controls as QQC2
import org.raye.ui

QQC2.AbstractButton {
    id: button

    property var items: []

    implicitHeight: Tokens.sizeControlCompact + Tokens.s2
    implicitWidth: label.implicitWidth + 2 * Tokens.s4
    hoverEnabled: true
    Accessible.role: Accessible.MenuItem
    Accessible.name: text

    // byKeys: the first choice is marked, for the arrow keys
    function openMenu(byKeys) {
        menu.openAt(button, 0, button.height + Tokens.s1, byKeys)
    }

    onClicked: openMenu(visualFocus)
    Keys.onPressed: event => {
        switch (event.key) {
        case Qt.Key_Down:
        case Qt.Key_Return:
        case Qt.Key_Enter: openMenu(true); break
        case Qt.Key_Left: parent.go(button, mirrored ? 1 : -1, false); break
        case Qt.Key_Right: parent.go(button, mirrored ? -1 : 1, false); break
        case Qt.Key_Escape: parent.leave(); break
        default: return
        }
        event.accepted = true
    }

    background: Rectangle {
        radius: Tokens.radiusControl
        color: menu.opened || button.pressed ? Tokens.fillSubtlePressed : button.hovered ? Tokens.fillSubtleHover : "transparent"
        FocusRing { radius: Tokens.radiusControl; target: button }
    }

    contentItem: QQC2.Label {
        id: label
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: button.text
        color: Tokens.textPrimary
        font: Tokens.body
    }

    ContextMenu {
        id: menu
        items: button.items
        onSideways: step => {
            menu.close()
            button.parent.go(button, step, true)
        }
        onChosen: button.parent.leave()
    }
}
