pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services
import "."

// Copies an ID: the same glyph and "ID" everywhere, only the font differs.
IconTextButton {
    id: root
    property string value: ""
    property string help: "Copy ID"
    property bool copied: false
    signal copySucceeded
    type: TextButton.Tonal
    horizontalPadding: Tokens.padding.small
    verticalPadding: 0
    spacing: 2
    icon: copied ? "check" : "content_copy"
    text: "ID"
    font: Tokens.font.body.medium
    disabled: !value
    enabled: !disabled
    activeFocusOnTab: enabled
    border.width: activeFocus ? 2 : 0
    border.color: Colours.palette.m3primary
    Accessible.name: help
    SharedWidgetToolTip {
        visible: root.hovered
        text: root.help
    }
    Timer {
        id: reset
        interval: 2000
        onTriggered: root.copied = false
    }
    onValueChanged: copied = false
    onClicked: {
        Quickshell.clipboardText = value;
        copied = true;
        copySucceeded();
        reset.restart();
    }
    Keys.onPressed: event => {
        if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) {
            event.accepted = true;
            if (!event.isAutoRepeat && enabled)
                clicked();
        }
    }
}
