import QtQuick
import QtQuick.Layouts

RowLayout {
    required property var style
    property string title: ""
    signal canceled
    function focusControl() { cancel.focusControl(); }
    SharedWidgetNativeText {
        style: parent.style
        text: parent.title
        Layout.fillWidth: true
    }
    SharedWidgetTextButton {
        id: cancel
        style: parent.style
        text: "Cancel"
        onClicked: parent.canceled()
    }
}
