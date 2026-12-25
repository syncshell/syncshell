pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

// Caelestia's outlined field floats its placeholder into the border, where it
// collides with Omarchy's caption above the field; this keeps the hint inside.
StyledTextField {
    id: root
    property string hint: ""
    placeholderText: ""
    // The shell's outline opens for a floating label even without one: this
    // closes it, on the same line and as thick.
    Rectangle {
        visible: root.activeFocus || root.text !== ""
        x: root.horizontalPadding - root.clampedRadius
        y: -1
        width: root.Tokens.spacing.extraSmall * 2 + 1
        height: 2
        // The thin line lies between two pixels, half on each.
        opacity: root.activeFocus ? 1 : 0.5
        color: root.isError ? Colours.palette.m3error : root.activeFocus ? Colours.palette.m3primary : Colours.palette.m3outline
    }
    StyledText {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: root.leftPadding
        anchors.rightMargin: root.rightPadding
        anchors.verticalCenter: parent.verticalCenter
        visible: !root.text && !root.preeditText
        text: root.hint
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: Colours.palette.m3outline
        font: root.font
    }
}
