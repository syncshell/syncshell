import QtQuick
import Quickshell.Io
import qs.Common
import "UiConstants.js" as UiConstants

// Copies an ID: the same glyph and "ID" everywhere, only fontSize and the
// height that goes with it differ.
SharedWidgetTextButton {
    id: root
    property string value: ""
    property string helpText: "Copy ID"
    property bool copied: false
    property string error: ""
    signal copySucceeded
    controlHeight: UiConstants.SMALL_CONTROL_HEIGHT
    horizontalPadding: Theme.spacingS
    iconGap: 2
    iconName: copied ? "check" : "content_copy"
    text: "ID"
    help: error || (copied ? "Copied" : helpText)
    enabled: value !== "" && !copy.running
    onValueChanged: copied = false
    onClicked: {
        error = "";
        copy.command = ["dms", "cl", "copy", value];
        copy.running = true;
    }
    Process {
        id: copy
        onExited: function (code) {
            root.copied = code === 0;
            root.error = code === 0 ? "" : "Could not copy the ID";
            if (code === 0)
                root.copySucceeded();
            reset.restart();
        }
    }
    Timer {
        id: reset
        interval: UiConstants.COPY_FEEDBACK_MS
        onTriggered: root.copied = false
    }
}
