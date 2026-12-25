// SPDX-FileCopyrightText: 2026 Raye Linux
// SPDX-License-Identifier: GPL-3.0-or-later

// A menu of the menu bar or of a right click. items is a list of
// { text, shortcut, enabled, separator, action }; action is called on a press.
// Up and Down go from choice to choice, Enter or Space takes one.

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.raye.ui

QQC2.Popup {
    id: menu

    property var items: []

    padding: Tokens.sizeMenuPadding
    modal: false
    focus: true
    closePolicy: QQC2.Popup.CloseOnEscape | QQC2.Popup.CloseOnPressOutside

    // Left or Right was pressed: the menu bar opens the next menu
    signal sideways(int step)
    signal chosen()

    function choices() {
        const found = []
        for (let i = 0; i < entries.count; ++i) {
            const button = entries.itemAt(i)?.item
            if (button && button.choice && button.enabled)
                found.push(button)
        }
        return found
    }
    // the next choice, going round; from none: the first or the last
    function move(step) {
        const all = choices()
        if (all.length === 0)
            return
        const at = all.findIndex(b => b.activeFocus)
        const to = at < 0 ? (step > 0 ? 0 : all.length - 1) : (at + step + all.length) % all.length
        all[to].forceActiveFocus(Qt.TabFocusReason)
    }

    // byKeys: the first choice is marked at once
    function openAt(item, x, y, byKeys = false) {
        parent = item
        menu.x = x
        menu.y = y
        open()
        column.forceActiveFocus()
        if (byKeys)
            move(1)
    }

    background: Rectangle {
        radius: Tokens.menuRadius
        color: Tokens.menuFill.a > 0 ? Tokens.menuFill : Tokens.bgTertiary
        border.color: Tokens.menuBorder
        border.width: 1
    }

    contentItem: ColumnLayout {
        id: column
        spacing: 0
        focus: true
        Accessible.role: Accessible.PopupMenu
        Keys.onPressed: event => {
            switch (event.key) {
            case Qt.Key_Down: menu.move(1); break
            case Qt.Key_Up: menu.move(-1); break
            case Qt.Key_Home: menu.choices()[0]?.forceActiveFocus(Qt.TabFocusReason); break
            case Qt.Key_End: menu.choices().pop()?.forceActiveFocus(Qt.TabFocusReason); break
            case Qt.Key_Left: menu.sideways(menu.mirrored ? 1 : -1); break
            case Qt.Key_Right: menu.sideways(menu.mirrored ? -1 : 1); break
            default: return
            }
            event.accepted = true
        }
        Repeater {
            id: entries
            model: menu.items
            delegate: Loader {
                id: entry
                required property var modelData
                Layout.fillWidth: true
                Layout.minimumWidth: 200
                sourceComponent: modelData.separator ? separator : choice

                Component {
                    id: separator
                    Item {
                        implicitHeight: Tokens.s3
                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.width - 2 * Tokens.s2
                            height: 1
                            color: Tokens.strokeDivider
                        }
                    }
                }
                Component {
                    id: choice
                    QQC2.AbstractButton {
                        id: item
                        readonly property bool choice: true
                        // under the pointer, or where the arrow keys are
                        readonly property bool marked: hovered || visualFocus
                        implicitHeight: Tokens.sizeMenuItem
                        enabled: entry.modelData.enabled !== false
                        hoverEnabled: true
                        text: entry.modelData.text
                        Accessible.role: Accessible.MenuItem
                        Keys.onReturnPressed: click()
                        Keys.onEnterPressed: click()
                        onClicked: {
                            menu.close()
                            menu.chosen()
                            entry.modelData.action()
                        }
                        background: RowFace {
                            radius: Tokens.menuItemRadius
                            hovered: parent.marked && parent.enabled
                            pressed: parent.pressed
                            hoverFace: Tokens.menuFace
                        }
                        contentItem: RowLayout {
                            spacing: Tokens.s7
                            QQC2.Label {
                                Layout.fillWidth: true
                                leftPadding: Tokens.s4
                                verticalAlignment: Text.AlignVCenter
                                text: entry.modelData.text
                                color: !item.enabled ? Tokens.textDisabled : item.marked && Tokens.menuFace ? Tokens.menuFace.text : Tokens.textPrimary
                                font: Tokens.body
                            }
                            QQC2.Label {
                                rightPadding: Tokens.s4
                                visible: !!entry.modelData.shortcut
                                text: entry.modelData.shortcut || ""
                                color: Tokens.textSecondary
                                font: Tokens.caption
                            }
                        }
                    }
                }
            }
        }
    }
}
