import QtQuick
import Quickshell

// Copies an ID: the same glyph and "ID" everywhere, only size and symbolSize
// differ.
SharedWidgetTextButton {
    id: root
    required property var controller
    property string value: ""
    // Omarchy confirms the copy with a passing notice.
    property string notice: "ID copied"
    readonly property bool copied: value !== "" && controller.copiedId === value
    objectName: "copy-id-" + value
    leadingSymbol: copied ? "check" : "copy"
    symbolSize: 16
    symbolGap: 4
    text: "ID"
    accessibleLabel: copied ? "Copied" : "Copy ID"
    compact: true
    enabled: value !== ""
    help: "Copy ID"
    onClicked: {
        Quickshell.clipboardText = value;
        controller.recordCopy(value);
        controller.service.actionNotice = notice;
    }
}
