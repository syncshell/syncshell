import QtQuick.Layouts
import QtQuick
import qs.modules.waffle.looks

WButton {
    id: root
    implicitWidth: nativeContent.implicitWidth + root.leftPadding + root.rightPadding + root.leftInset + root.rightInset
    implicitHeight: nativeContent.implicitHeight + root.topPadding + root.bottomPadding + root.topInset + root.bottomInset
    property color contentColor: Looks.colors.fg
    property bool destructive: false
    property string selectionState: ""
    property string label: ""
    // The same label with marked parts.
    property string richText: ""
    property bool dimmed: false
    property string leadingSymbol: ""
    property int leadingSize: 16
    property int symbolGap: 8
    property string trailingSymbol: ""
    property bool busy: false
    property real pixelSize: Looks.font.pixelSize.normal
    property bool leftAlign: false
    property string accessibleLabel: label
    property bool selected: false
    property bool tonal: false
    property bool onAccent: checked
    // As the shell's own WBorderedButton.
    Binding on colBackground {
        when: root.tonal
        value: Looks.colors.bg2
    }
    border.width: tonal ? 1 : 0
    border.color: Looks.colors.bg2Border
    property string help: ""
    signal activated
    signal alternate
    text: label
    checked: selected
    focusPolicy: Qt.StrongFocus
    Accessible.name: root.accessibleLabel
    Accessible.description: root.help
    onClicked: activated()
    altAction: () => root.alternate()
    Keys.onPressed: event => {
        if (event.isAutoRepeat)
            event.accepted = true;
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            // Qt leaves Enter to the desktop theme, which may not have it.
            event.accepted = true;
            root.click();
        }
    }
    Keys.onReleased: event => {
        if (event.isAutoRepeat)
            event.accepted = true;
    }
    contentItem: RowLayout {
        id: nativeContent
        spacing: root.symbolGap
        opacity: root.enabled && !root.dimmed ? 1 : 0.4
        NativeSelectionMark {
            selection: root.selectionState
            visible: root.selectionState !== ""
        }
        FluentIcon {
            visible: root.busy
            icon: "arrow-sync"
            implicitSize: 16
            color: root.contentColor
            RotationAnimator on rotation {
                running: root.busy
                from: 0
                to: 360
                duration: 1200
                loops: Animation.Infinite
            }
        }
        NativeSymbol {
            visible: root.leadingSymbol !== "" && !root.busy
            name: root.leadingSymbol
            size: root.leadingSize
            color: root.contentColor
        }
        WText {
            Layout.fillWidth: root.trailingSymbol === ""
            color: root.checked && root.enabled ? Looks.colors.accentFg : root.contentColor
            text: root.richText || root.label
            textFormat: root.richText ? Text.StyledText : Text.PlainText
            horizontalAlignment: root.leftAlign ? Text.AlignLeft : Text.AlignHCenter
            elide: Text.ElideRight
            font: root.font
        }
        NativeSymbol {
            visible: root.trailingSymbol !== ""
            name: root.trailingSymbol
            size: root.pixelSize
            color: root.contentColor
        }
        Item {
            visible: root.trailingSymbol !== ""
            Layout.fillWidth: true
        }
    }
    Rectangle {
        anchors.fill: parent
        // On the accent itself a frame of that color would not show.
        anchors.margins: root.onAccent ? 3 : 1
        color: "transparent"
        border.width: root.activeFocus ? 2 : 0
        border.color: root.onAccent ? Looks.colors.accentFg : Looks.colors.accent
        radius: root.radius
    }
    NativeToolTip {
        text: root.help
        visible: root.hovered && text !== ""
    }
}
