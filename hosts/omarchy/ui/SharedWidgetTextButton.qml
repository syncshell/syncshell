import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Text button at control size; busy or inactive, it shows an inert copy.
Item {
    id: root

    // The key that does the same, in front of the text: "[w]" and "ebUI".
    property string keyText: ""
    property color keyColor: foreground
    property string text: ""
    property string busyText: text
    property string iconText: ""
    property string tooltipText: ""
    property bool busy: false
    property bool canActivate: true
    property bool selected: false
    property bool bordered: false
    property bool focusable: false
    property bool hasCursor: false
    property color foreground: Commons.Color.foreground
    property color busyForeground: foreground
    property color disabledForeground: Qt.darker(foreground, 1.6)
    property color tooltipBackground: Commons.Color.tooltip.background
    property color tooltipForeground: Commons.Color.tooltip.text
    property color tooltipBorder: Commons.Color.tooltip.border
    property string fontFamily: Style.font.family
    property real fontSize: Style.font.body
    property real iconSize: Style.font.icon
    property real horizontalPadding: Style.spacing.controlPaddingX
    property real verticalPadding: Style.spacing.controlPaddingY

    readonly property bool interactive: enabled && canActivate && !busy
    readonly property bool inputTargetEnabled: interactiveButton.visible && interactiveButton.enabled
    readonly property color inertForeground: busy ? busyForeground : disabledForeground
    readonly property string inertText: busy ? busyText : text
    readonly property real busyIconRotation: inertIcon.rotation
    readonly property real inertContentWidth: inertIcon.implicitWidth + inertLabel.implicitWidth + (iconText !== "" && inertText !== "" ? Style.spacing.controlGap : 0)
    signal clicked
    signal hovered(bool isHovered)

    function activate() {
        if (!interactive)
            return false;
        clicked();
        return true;
    }

    // Omarchy's button has one color for its text.
    component KeyLabel: Row {
        property color keyColor
        property color textColor

        visible: root.keyText !== ""
        anchors.centerIn: parent

        Repeater {
            model: [root.keyText, root.text]

            Text {
                required property int index
                required property string modelData
                textFormat: Text.PlainText
                text: modelData
                color: index === 0 ? keyLabel.keyColor : keyLabel.textColor
                font.family: root.fontFamily
                font.pixelSize: root.fontSize
            }
        }
    }

    implicitWidth: Math.max(interactiveButton.implicitWidth, keyLabel.implicitWidth + horizontalPadding * 2 + inertButton.borderLeft + inertButton.borderRight, inertContentWidth + horizontalPadding * 2 + inertButton.borderLeft + inertButton.borderRight)
    implicitHeight: interactiveButton.implicitHeight

    HoverHandler {
        id: tooltipHover
        onHoveredChanged: root.hovered(hovered)
    }

    SharedWidgetToolTip {
        visible: root.tooltipText !== "" && tooltipHover.hovered
        text: root.tooltipText
        tooltipBackground: root.tooltipBackground
        tooltipForeground: root.tooltipForeground
        tooltipBorder: root.tooltipBorder
        fontFamily: root.fontFamily
    }

    Button {
        id: interactiveButton
        anchors.fill: parent
        visible: root.interactive
        text: root.keyText === "" ? root.text : ""
        iconText: root.iconText
        tooltipText: ""
        bordered: root.bordered
        selected: root.selected
        focusable: root.focusable
        hasCursor: root.hasCursor
        foreground: root.foreground
        fontFamily: root.fontFamily
        fontSize: root.fontSize
        iconSize: root.iconSize
        horizontalPadding: root.horizontalPadding
        verticalPadding: root.verticalPadding
        onClicked: root.activate()

        KeyLabel {
            id: keyLabel
            keyColor: root.keyColor
            textColor: root.foreground
        }
    }

    BorderSurface {
        id: inertButton
        anchors.fill: parent
        visible: !root.interactive
        color: "transparent"
        radius: Style.cornerRadius
        borderSpec: root.bordered ? Border.controlSpec("normal", root.inertForeground, Commons.Color.accent) : Border.none()

        HoverHandler {
            id: inertHover
            cursorShape: Qt.ArrowCursor
        }

        KeyLabel {
            keyColor: root.inertForeground
            textColor: root.inertForeground
        }

        Row {
            visible: root.keyText === ""
            anchors.centerIn: parent
            spacing: Style.spacing.controlGap

            Text {
                id: inertIcon
                textFormat: Text.PlainText
                visible: root.iconText !== ""
                text: root.iconText
                color: root.inertForeground
                font.family: root.fontFamily
                font.pixelSize: root.iconSize
                transformOrigin: Item.Center
                anchors.verticalCenter: parent.verticalCenter

                RotationAnimation on rotation {
                    from: 0
                    to: 360
                    duration: 900
                    loops: Animation.Infinite
                    running: root.busy
                }
            }

            Text {
                id: inertLabel
                textFormat: Text.PlainText
                visible: root.inertText !== ""
                text: root.inertText
                color: root.inertForeground
                font.family: root.fontFamily
                font.pixelSize: root.fontSize
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
}
