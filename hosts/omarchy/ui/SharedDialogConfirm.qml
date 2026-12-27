pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Item {
    id: root

    property bool opened: false
    property string message: ""
    // StyledText callers must escape any user data they embed.
    property int messageFormat: Text.PlainText
    // A web address below the message; the arrow up goes there.
    property string link: ""
    property string cancelText: "Cancel"
    property string confirmText: "Confirm"
    // As in Omarchy's own dialog: cancel is left and preselected.
    property int selectedIndex: 0
    readonly property bool confirming: selectedIndex === 1
    readonly property bool linkSelected: selectedIndex === 2
    property color action: Commons.Color.accent
    property color background: Commons.Color.background
    property color foreground: Commons.Color.foreground
    property color scrim: Util.alpha(background, 0.7)
    property color selectedBackground: Util.alpha(Commons.Color.foreground, 0.08)
    property color selectedText: Commons.Color.accent
    property string fontFamily: Style.font.family

    signal canceled
    signal confirmed
    signal linkOpened

    function move(dy) {
        if (linkSelected)
            selectedIndex = dy < 0 ? 2 : 0;
        else
            selectedIndex = link !== "" && dy < 0 ? 2 : 1 - selectedIndex;
    }

    visible: opened
    implicitWidth: Style.space(390)
    onOpenedChanged: if (opened) {
        selectedIndex = 0;
        pointerGate.reset();
    }

    // A question can open right under a resting pointer; only a moving one
    // selects.
    PointerMoveGate {
        id: pointerGate
        referenceItem: root
    }

    Rectangle {
        anchors.fill: parent
        color: root.scrim

        // Keeps the mouse from everything behind the question.
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.AllButtons
            onClicked: root.canceled()
            onWheel: {}
        }

        BorderSurface {
            id: card
            width: Math.min(parent.width - Style.space(12), root.implicitWidth)
            height: card.contentTopInset + card.contentBottomInset + messageText.implicitHeight + (linkText.visible ? linkText.implicitHeight : 0) + Style.space(12) + Style.spacing.controlHeight
            anchors.centerIn: parent
            color: root.background
            borderSpec: Border.flat(root.selectedText, Style.normalBorderWidth)
            padding: Style.space(12)
            radius: Style.cornerRadius

            MouseArea {
                anchors.fill: parent
                onClicked: {}
            }

            Item {
                anchors.fill: parent
                anchors.topMargin: card.contentTopInset
                anchors.rightMargin: card.contentRightInset
                anchors.bottomMargin: card.contentBottomInset
                anchors.leftMargin: card.contentLeftInset

                Text {
                    id: messageText
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    text: root.message
                    textFormat: root.messageFormat
                    color: root.foreground
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.body
                    // A long folder name has no place to break and must still wrap.
                    wrapMode: Text.Wrap
                }

                Text {
                    id: linkText
                    visible: root.link !== ""
                    anchors.left: parent.left
                    anchors.top: messageText.bottom
                    width: Math.min(implicitWidth, parent.width)
                    text: root.link
                    textFormat: Text.PlainText
                    color: root.action
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.body
                    font.underline: true
                    wrapMode: Text.Wrap

                    Rectangle {
                        anchors.fill: parent
                        z: -1
                        color: root.linkSelected ? Util.alpha(root.action, 0.22) : "transparent"
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: function (mouse) {
                            if (pointerGate.moved(this, mouse))
                                root.selectedIndex = 2;
                        }
                        onClicked: root.linkOpened()
                    }
                }

                Row {
                    id: actions
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    spacing: Style.space(6)

                    Repeater {
                        model: [
                            {
                                text: root.cancelText,
                                confirm: false
                            },
                            {
                                text: root.confirmText,
                                confirm: true
                            }
                        ]

                        BorderSurface {
                            id: actionButton

                            required property int index
                            required property var modelData

                            readonly property bool selected: root.selectedIndex === actionButton.index
                            readonly property color tone: actionButton.modelData.confirm ? root.action : root.selectedText

                            width: (actions.width - actions.spacing) / 2
                            height: Style.spacing.controlHeight
                            color: actionButton.selected ? (actionButton.modelData.confirm ? Util.alpha(root.action, 0.22) : root.selectedBackground) : "transparent"
                            borderSpec: Border.flat(actionButton.selected ? actionButton.tone : Util.alpha(actionButton.modelData.confirm ? root.action : root.foreground, actionButton.modelData.confirm ? 0.56 : 0.38), Style.normalBorderWidth)
                            radius: 0

                            Text {
                                anchors.centerIn: parent
                                text: actionButton.modelData.text
                                textFormat: Text.PlainText
                                color: actionButton.modelData.confirm || actionButton.selected ? actionButton.tone : root.foreground
                                font.family: root.fontFamily
                                font.pixelSize: Style.font.caption
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onPositionChanged: function (mouse) {
                                    if (pointerGate.moved(this, mouse))
                                        root.selectedIndex = actionButton.index;
                                }
                                onClicked: {
                                    if (actionButton.modelData.confirm)
                                        root.confirmed();
                                    else
                                        root.canceled();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
