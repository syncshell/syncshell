import QtQuick.Layouts
import qs.modules.common
import QtQuick
import qs.modules.common.widgets

RippleButton {
    id: root
    implicitWidth: nativeContent.implicitWidth + leftPadding + rightPadding
    implicitHeight: nativeContent.implicitHeight + topPadding + bottomPadding
    property color contentColor: Appearance.colors.colOnLayer0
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
    property real pixelSize: Appearance.font.pixelSize.small
    property bool leftAlign: false
    property string accessibleLabel: label
    property bool selected: false
    property bool tonal: false
    property bool onAccent: toggled
    Binding on colBackground {
        when: root.tonal
        value: Appearance.colors.colSecondaryContainer
    }
    Binding on colBackgroundHover {
        when: root.tonal
        value: Appearance.colors.colSecondaryContainerHover
    }
    Binding on colRipple {
        when: root.tonal
        value: Appearance.colors.colSecondaryContainerActive
    }
    property string help: ""
    signal activated
    signal alternate
    buttonText: label
    toggled: selected
    focusPolicy: Qt.StrongFocus
    Accessible.name: root.accessibleLabel
    Accessible.description: root.help
    horizontalPadding: 12
    verticalPadding: 8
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
        opacity: root.dimmed ? 0.4 : 1
        NativeSelectionMark {
            selection: root.selectionState
            visible: root.selectionState !== ""
        }
        MaterialSymbol {
            visible: root.busy
            text: "sync"
            iconSize: Appearance.font.pixelSize.normal
            color: root.contentColor
            RotationAnimator on rotation {
                running: root.busy
                from: 360
                to: 0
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
        StyledText {
            Layout.fillWidth: root.trailingSymbol === ""
            font.pixelSize: root.pixelSize
            color: root.toggled && root.enabled ? Appearance.colors.colOnPrimary : root.contentColor
            text: root.richText || root.label
            textFormat: root.richText ? Text.StyledText : Text.PlainText
            horizontalAlignment: root.leftAlign ? Text.AlignLeft : Text.AlignHCenter
            elide: Text.ElideRight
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
        anchors.margins: root.onAccent ? 4 : 1
        color: "transparent"
        border.width: root.activeFocus ? 2 : 0
        border.color: root.onAccent ? Appearance.colors.colOnPrimary : Appearance.colors.colPrimary
        radius: root.buttonRadius
    }
    NativeToolTip {
        text: root.help
        visible: root.hovered && text !== ""
    }
}
