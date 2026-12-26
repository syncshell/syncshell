import QtQuick
import Quickshell

// Omarchy's copy glyph beside a name, or with a caption its one button of both.
SharedWidgetIconButton {
    id: root
    square: false
    required property var controller
    property string value: ""
    property string caption: ""
    // Omarchy confirms the copy with a passing notice.
    property string notice: "ID copied"
    readonly property bool copied: value !== "" && controller.copiedId === value
    objectName: "copy-id-" + value
    actionIcon: copied ? "check" : "copy"
    text: caption || accessibleLabel
    accessibleLabel: copied ? "Copied" : "Copy ID"
    iconOnly: caption === ""
    leadingSymbol: caption === "" ? "" : actionIcon
    size: caption === "" ? "" : "caption"
    compact: caption !== ""
    compactPadding: 4
    symbolGap: 4
    enabled: value !== ""
    help: "Copy ID"
    onClicked: {
        Quickshell.clipboardText = value;
        controller.recordCopy(value);
        controller.service.actionNotice = notice;
    }
}
