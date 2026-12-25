pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import qs.components
import qs.services
import "."

// One line of Omarchy's view options. The ring is the shell's own radio button
// (StyledRadioButton), which has no keyboard focus or hover text; the shell has
// no checkbox, so that is the icon font's, as in the lists.
StyledRect {
    id: root
    property string text: ""
    property string help: ""
    property bool checked: false
    property bool mixed: false
    property bool radio: false
    signal activated
    implicitWidth: label.x + label.implicitWidth + Tokens.padding.small
    implicitHeight: Math.max(20, label.implicitHeight) + Tokens.padding.extraSmall * 2
    radius: Tokens.rounding.small
    border.width: activeFocus ? 2 : 0
    border.color: Colours.palette.m3primary
    activeFocusOnTab: true
    Accessible.role: radio ? Accessible.RadioButton : Accessible.CheckBox
    Accessible.name: text
    Accessible.checked: checked
    Keys.onPressed: event => {
        if (![Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key))
            return;
        event.accepted = true;
        if (!event.isAutoRepeat)
            activated();
    }
    StateLayer {
        color: Colours.palette.m3onSurface
        onClicked: root.activated()
    }
    Item {
        id: mark
        x: root.Tokens.padding.small
        anchors.verticalCenter: parent.verticalCenter
        width: 20
        height: 20
        Rectangle {
            anchors.fill: parent
            visible: root.radio
            radius: 10
            color: "transparent"
            border.width: 2
            border.color: root.checked ? Colours.palette.m3primary : Colours.palette.m3onSurfaceVariant
            Rectangle {
                anchors.centerIn: parent
                visible: root.checked
                width: 8
                height: 8
                radius: 4
                color: Colours.palette.m3primary
            }
        }
        MaterialIcon {
            anchors.centerIn: parent
            visible: !root.radio
            text: root.mixed ? "indeterminate_check_box" : root.checked ? "check_box" : "check_box_outline_blank"
            color: root.checked || root.mixed ? Colours.palette.m3primary : Colours.palette.m3onSurfaceVariant
            fontStyle: root.Tokens.font.icon.medium
        }
    }
    StyledText {
        id: label
        anchors.left: mark.right
        anchors.leftMargin: root.Tokens.spacing.small
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        textFormat: Text.PlainText
    }
    SharedWidgetToolTip {
        visible: hover.hovered && !!root.help
        text: root.help
    }
    HoverHandler {
        id: hover
    }
}
