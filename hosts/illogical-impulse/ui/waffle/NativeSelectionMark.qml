import QtQuick
import qs.modules.waffle.looks

Rectangle {
    id: root
    property string selection: "empty"
    // Windows' radio button: a thick accent ring around the pane's color.
    readonly property bool radio: selection.indexOf("radio") === 0
    readonly property bool plain: selection === "empty" || selection === "radio"
    implicitWidth: 18
    implicitHeight: 18
    radius: radio ? 9 : 3
    color: plain || radio ? "transparent" : Looks.colors.accent
    border.width: selection === "radio-checked" ? 5 : 1
    border.color: plain ? Looks.colors.subfg : Looks.colors.accent
    FluentIcon {
        anchors.centerIn: parent
        implicitSize: 14
        icon: root.selection === "mixed" ? "subtract" : "checkmark"
        color: Looks.colors.accentFg
        visible: !root.plain && !root.radio
    }
}
