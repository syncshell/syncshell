import QtQuick
import QtQuick.Layouts
import qs.modules.waffle.looks

WChoiceButton {
    id: root
    implicitWidth: nativeContent.implicitWidth + root.leftPadding + root.rightPadding + root.leftInset + root.rightInset
    implicitHeight: nativeContent.implicitHeight + root.topPadding + root.bottomPadding + root.topInset + root.bottomInset
    property string label: ""
    property bool selected: false
    property string help: ""
    property string statusText: ""
    // Omarchy's rows: one line, the state as a dot, its words on hover.
    property bool dot: false
    property bool multiple: false
    property color statusColor: "transparent"
    property bool current: false
    Accessible.name: label
    Accessible.description: help || statusText
    Accessible.selected: selected
    signal activated
    signal alternate
    text: label
    checked: selected
    focusPolicy: Qt.StrongFocus
    onClicked: activated()
    altAction: () => root.alternate()
    Keys.onPressed: event => {
        if (event.isAutoRepeat)
            event.accepted = true;
    }
    Keys.onReleased: event => {
        if (event.isAutoRepeat)
            event.accepted = true;
    }
    contentItem: RowLayout {
        id: nativeContent
        spacing: 8
        NativeSelectionMark {
            visible: root.multiple
            selection: root.selected ? "checked" : "empty"
        }
        WText {
            Layout.fillWidth: true
            text: root.label
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.bold: root.current
        }
        WText {
            visible: text !== ""
            Layout.maximumWidth: root.width * 0.45
            text: root.statusText
            opacity: 0.7
            textFormat: Text.PlainText
            elide: Text.ElideRight
        }
        Rectangle {
            visible: root.dot
            implicitWidth: 7
            implicitHeight: 7
            radius: 3.5
            color: root.statusColor
        }
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        color: "transparent"
        border.width: root.activeFocus ? 2 : 0
        border.color: Looks.colors.accent
        radius: root.radius
    }
    NativeToolTip {
        text: root.help
        visible: root.hovered && text !== ""
    }
}
