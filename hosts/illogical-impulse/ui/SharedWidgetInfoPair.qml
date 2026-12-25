import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root
    required property var style
    property string label: ""
    property string value: ""
    property string tone: "foreground"
    property int valueAlignment: Text.AlignLeft
    SharedWidgetCaption {
        style: parent.style
        Layout.preferredWidth: 96
        Layout.alignment: Qt.AlignTop
        text: parent.label
    }
    SharedWidgetNativeText {
        style: parent.style
        text: parent.value
        tone: parent.tone
        horizontalAlignment: parent.valueAlignment
        Layout.fillWidth: true
    }
}
