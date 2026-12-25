import QtQuick
import Quickshell

// Omarchy's copy glyph beside a name.
SharedWidgetIconButton {
    id: root
    square: false
    required property var controller
    property string value: ""
    // Omarchy confirms the copy with a passing notice.
    property string notice: "ID copied"
    readonly property bool copied: value !== "" && controller.copiedId === value
    objectName: "copy-id-" + value
    actionIcon: copied ? "check" : "copy"
    text: copied ? "Copied" : "Copy ID"
    enabled: value !== ""
    help: "Copy ID"
    onClicked: {
        Quickshell.clipboardText = value;
        controller.recordCopy(value);
        controller.service.actionNotice = notice;
    }
}
