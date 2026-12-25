import QtQuick
import qs.modules.waffle.looks

// Windows' text box: a filled frame with a stronger line below, which turns to
// the accent with the keyboard.
WTextField {
    id: root
    selectByMouse: true
    placeholderTextColor: Looks.colors.subfg
    background: Rectangle {
        color: Looks.colors.bg2
        radius: Looks.radius.medium
        border.width: 1
        border.color: Looks.colors.controlBgInactive
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: 3
            anchors.rightMargin: 3
            height: root.activeFocus ? 2 : 1
            color: root.activeFocus ? Looks.colors.accent : Looks.colors.controlBg
        }
    }
}
