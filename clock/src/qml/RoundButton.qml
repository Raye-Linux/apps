// SPDX-FileCopyrightText: 2026 Raye Linux
// SPDX-License-Identifier: GPL-3.0-or-later

// A round button with one glyph: the accent one starts and pauses, the
// plain ones reset, mark a lap or add. A soft press shrinks it a little.
// A look with glossy keys (Tokens.glossy) gives it such a key, a look with
// square buttons a square one.

import QtQuick
import QtQuick.Controls as QQC2
import org.raye.ui

QQC2.AbstractButton {
    id: button

    property string glyph
    property bool accent: false
    property string tip
    property real size: 40
    readonly property var face: Tokens.glossy ? Tokens.face(accent, enabled, hovered, pressed) : null
    readonly property real corner: Tokens.radiusControl === 0 ? 0 : size / 2

    implicitWidth: size
    implicitHeight: size
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.name: tip
    QQC2.ToolTip.visible: tip !== "" && hovered
    QQC2.ToolTip.delay: 700
    QQC2.ToolTip.text: tip

    scale: pressed ? 0.94 : 1
    Behavior on scale { NumberAnimation { duration: Tokens.durationFaster; easing.type: Easing.OutCubic } }

    background: Rectangle {
        radius: button.corner
        color: button.face ? "transparent" : !button.enabled ? (button.accent ? Tokens.accentDisabled : Tokens.fillControlDisabled)
             : button.accent ? (button.pressed ? Tokens.accentPressed : button.hovered ? Tokens.accentHover : Tokens.accent)
             : button.pressed ? Tokens.fillControlPressedSolid : button.hovered ? Tokens.fillControlHoverSolid : Tokens.fillControlSolid
        border.width: button.accent || button.face ? 0 : 1
        border.color: Tokens.strokeControlSolid
        Behavior on color { ColorAnimation { duration: Tokens.durationFaster } }
        Loader {
            active: button.face !== null
            anchors.fill: parent
            sourceComponent: GlossFace {
                objectName: "roundKey"
                face: button.face
                radius: button.corner
            }
        }
        FocusRing {
            anchors.fill: parent
            radius: button.corner
            visible: button.visualFocus
        }
    }

    contentItem: Item {
        Glyph {
            anchors.centerIn: parent
            width: button.size >= 48 ? 20 : 16
            height: width
            kind: button.glyph
            color: button.face ? button.face.text : button.accent ? Tokens.textOnAccent : button.enabled ? Tokens.textPrimary : Tokens.textDisabled
        }
    }
}
