pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.components.containers
import qs.services
import "."
import "../models/PanelModel.js" as Model

QQC.Popup {
    id: root
    required property var controller
    // The command window sends nothing, so nothing has to finish first.
    readonly property bool busy: root.controller.busy && !root.controller.view.confirmation?.copy
    // As in Caelestia's own dialogs; the arrow keys follow it.
    readonly property bool actionLeft: false
    // Popup items carry no screen; resolve tokens through the visual parent.
    readonly property Item tokens: parent
    modal: true
    focus: true
    // Omarchy's dim answers no; an answer already sent can no longer be taken back.
    closePolicy: root.busy ? QQC.Popup.NoAutoClose : QQC.Popup.CloseOnPressOutside
    // Fitted to its widest part, the text or the answers, as Noctalia's and
    // Omarchy's: the space after the content matches the padding before it.
    width: Math.min(400, parent.width, Math.ceil(Math.max(titleText.implicitWidth, detailText.implicitWidth, link.visible ? link.implicitWidth : 0,
        errorText.visible ? errorText.implicitWidth : 0, answers.neededWidth)) + leftPadding + rightPadding)
    height: Math.min(parent.height, contentColumn.implicitHeight + padding * 2)
    x: Math.round((parent.width - width) / 2)
    y: Math.max(0, Math.round((parent.height - height) / 2))
    padding: tokens.Tokens.padding.large
    // Return focus to the control that asked for confirmation, not the tabs.
    property Item returnFocus: null
    onAboutToShow: returnFocus = parent?.Window.window?.activeFocusItem ?? null
    onOpened: cancel.forceActiveFocus()
    onClosed: {
        if (root.controller.view.confirmation)
            root.controller.cancelConfirmation();
        const target = returnFocus;
        returnFocus = null;
        if (target)
            Qt.callLater(() => {
                if (target.visible && target.enabled)
                    target.forceActiveFocus();
            });
    }
    background: StyledRect {
        color: Colours.palette.m3surfaceContainerHigh
        radius: root.tokens.Tokens.rounding.large
    }
    // Dim the panel behind, as Omarchy's and DMS's confirmations do.
    QQC.Overlay.modal: StyledRect {
        color: Qt.rgba(0, 0, 0, 0.45)
        radius: root.tokens.Tokens.rounding.large
    }
    contentItem: ColumnLayout {
        id: contentColumn
        spacing: root.tokens.Tokens.spacing.medium
        StyledText {
            id: titleText
            Layout.fillWidth: true
            text: root.controller.view.confirmation?.title || ""
            textFormat: Text.StyledText
            font: root.tokens.Tokens.font.title.small
            wrapMode: Text.Wrap
        }
        StyledFlickable {
            id: detailsScroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitHeight: details.implicitHeight
            contentWidth: width
            contentHeight: details.implicitHeight
            clip: true
            interactive: contentHeight > height
            QQC.ScrollBar.vertical: StyledScrollBar {
                flickable: detailsScroll
            }
            ColumnLayout {
                id: details
                width: parent.width
                StyledText {
                    id: detailText
                    Layout.fillWidth: true
                    text: root.controller.view.confirmation?.detail || ""
                    textFormat: Text.PlainText
                    color: Colours.palette.m3onSurfaceVariant
                    wrapMode: Text.Wrap
                }
                SharedWidgetTextButton {
                    id: link
                    Layout.leftMargin: -horizontalPadding
                    visible: caption !== ""
                    type: TextButton.Text
                    fitCaption: true
                    underlined: true
                    caption: root.controller.view.confirmation?.link || ""
                    onClicked: root.controller.openAppPage()
                }
                StyledText {
                    id: errorText
                    Layout.fillWidth: true
                    text: root.controller.error
                    textFormat: Text.PlainText
                    visible: !!text
                    wrapMode: Text.Wrap
                    color: Model.statusColour(Colours.palette, "error")
                }
            }
        }
        // The safe answer is preselected. No red: no question deletes a file.
        RowLayout {
            id: answers
            // Both the same whole number of pixels; the layout itself would
            // give an odd one to the first.
            readonly property real answerWidth: Math.floor((contentColumn.width - spacing) / 2)
            readonly property real neededWidth: Math.max(confirmButton.implicitWidth, cancel.implicitWidth) * 2 + spacing
            layoutDirection: root.actionLeft ? Qt.LeftToRight : Qt.RightToLeft
            SharedWidgetTextButton {
                id: confirmButton
                Layout.preferredWidth: answers.answerWidth
                fitCaption: true
                caption: root.controller.view.confirmation?.confirm || ""
                primary: true
                busy: root.busy
                onClicked: root.controller.acceptConfirmation()
                // The usual focus frame has the button's own color here.
                StyledRect {
                    anchors.fill: parent
                    anchors.margins: 3
                    visible: confirmButton.activeFocus
                    color: "transparent"
                    radius: confirmButton.radius - 3
                    border.width: 2
                    border.color: Colours.palette.m3onPrimary
                }
            }
            SharedWidgetTextButton {
                id: cancel
                Layout.preferredWidth: answers.answerWidth
                fitCaption: true
                caption: root.controller.view.confirmation?.cancel || ""
                disabled: root.busy
                onClicked: root.controller.cancelConfirmation()
            }
        }
        Keys.onEscapePressed: root.controller.cancelConfirmation()
        Keys.onLeftPressed: (root.actionLeft ? confirmButton : cancel).forceActiveFocus()
        Keys.onUpPressed: event => {
            event.accepted = link.visible;
            if (link.visible)
                link.forceActiveFocus();
        }
        Keys.onDownPressed: event => {
            event.accepted = link.activeFocus;
            if (link.activeFocus)
                cancel.forceActiveFocus();
        }
        Keys.onRightPressed: (root.actionLeft ? cancel : confirmButton).forceActiveFocus()
    }
    Connections {
        target: root.controller
        function onViewChanged() {
            if (root.controller.view.confirmation)
                root.open();
            else
                root.close();
        }
    }
    Component.onCompleted: if (controller.view.confirmation)
        open()
}
