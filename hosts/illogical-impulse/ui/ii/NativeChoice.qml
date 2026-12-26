import qs.modules.common
import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets

RippleButton {
    id: root
    property string label: ""
    property bool selected: false
    property string help: ""
    property string statusText: ""
    property bool info: false
    property color infoColor: "transparent"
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
    buttonText: label
    toggled: selected
    // The colors of ii's own menus.
    colBackgroundToggled: Appearance.colors.colSecondaryContainer
    colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
    colRippleToggled: Appearance.colors.colSecondaryContainerActive
    focusPolicy: Qt.StrongFocus
    horizontalPadding: 12
    verticalPadding: 8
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
        spacing: 8
        NativeSelectionMark {
            visible: root.multiple
            selection: root.selected ? "checked" : "empty"
        }
        StyledText {
            Layout.fillWidth: true
            text: root.label
            color: root.toggled ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer3
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.bold: root.current
        }
        NativeSymbol {
            visible: root.info
            name: "info"
            size: 14
            color: root.infoColor
        }
        StyledText {
            visible: text !== ""
            Layout.maximumWidth: root.width * 0.45
            text: root.statusText
            color: root.toggled ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer3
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
            // The dot alone is too small to hit.
            Item {
                objectName: "status-target"
                anchors.centerIn: parent
                width: 15
                height: 15
                HoverHandler {
                    id: dotHover
                }
                // A window of its own, as on the bar's tray icons: the dot is
                // too close to the panel's edge for a tip inside to be centred.
                PopupToolTip {
                    text: root.help
                    extraVisibleCondition: dotHover.hovered && root.help !== ""
                }
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        color: "transparent"
        border.width: root.activeFocus ? 2 : 0
        border.color: Appearance.colors.colPrimary
        radius: root.buttonRadius
    }
    NativeToolTip {
        text: root.help
        // A state explains itself at its dot.
        visible: root.hovered && text !== "" && !root.dot
    }
}
