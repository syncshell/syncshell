import QtQuick
import qs.Common
import qs.DCommon.Widgets
import "UiConstants.js" as UiConstants

// One checkbox or radio button with its label, drawn with the symbols Dux uses
// in its own menus and settings.
FocusScope {
    id: root
    property string text: ""
    property string help: ""
    property bool checked: false
    property bool mixed: false
    property bool radio: false
    signal activated

    implicitWidth: row.implicitWidth + Theme.spacingS * 2
    implicitHeight: UiConstants.CONTROL_HEIGHT
    activeFocusOnTab: enabled
    Accessible.role: radio ? Accessible.RadioButton : Accessible.CheckBox
    Accessible.name: text
    Accessible.checked: checked
    Keys.onPressed: event => {
        if ([Qt.Key_Space, Qt.Key_Return, Qt.Key_Enter].indexOf(event.key) < 0)
            return;
        event.accepted = true;
        if (!event.isAutoRepeat)
            root.activated();
    }
    StyledRect {
        anchors.fill: parent
        radius: Theme.cornerRadiusXS
        color: "transparent"
        FocusRing {
            visible: root.activeFocus
        }
        Row {
            id: row
            anchors.left: parent.left
            anchors.leftMargin: Theme.spacingS
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.spacingS
            DIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: root.radio ? (root.checked ? "radio_button_checked" : "radio_button_unchecked") : root.mixed ? "indeterminate_check_box" : root.checked ? "check_box" : "check_box_outline_blank"
                size: 18
                color: root.checked || root.mixed ? Theme.primary : Theme.onSurfaceVariant
            }
            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: root.text
                textFormat: Text.PlainText
                wrapMode: Text.NoWrap
            }
        }
        StateLayer {
            anchors.fill: parent
            tooltipText: root.help || null
            onClicked: root.activated()
        }
    }
}
