import QtQuick
import qs.Common
import qs.DCommon.Widgets
import "../models/PanelModel.js" as Model
import "UiConstants.js" as UiConstants

// A question as Dux asks it: the safe answer left and preselected, the action
// right in the accent color, each half as wide as the text. Dux keeps red for
// real loss; none of these deletes a file.
FocusScope {
    id: root
    property var controller: null
    readonly property var request: controller ? controller.confirmation : null
    readonly property var target: request ? request.target : ({})
    readonly property string action: request ? request.action : ""
    readonly property var text: Model.confirmText(action, target)
    // The command window sends nothing, so nothing has to finish first.
    readonly property bool busy: !!controller && controller.busy && action !== "app.command"
    // 0 confirms, 1 cancels, 2 opens the address above them.
    property int selectedButton: 1
    implicitHeight: content.implicitHeight
    focus: true
    function selectCancel() {
        selectedButton = 1;
        // The ring follows the reason, which a focused button does not take.
        cancelButton.focus = false;
        cancelButton.forceActiveFocus(Qt.TabFocusReason);
    }
    function activate(button) {
        if (!root.controller || root.busy)
            return;
        if (button === 2)
            root.controller.openAppPage();
        else if (button === 0)
            root.controller.acceptConfirmation();
        else
            root.controller.cancelConfirmation();
    }
    Component.onCompleted: selectCancel()
    onRequestChanged: selectCancel()
    Keys.onPressed: event => {
        if (event.isAutoRepeat || busy) {
            event.accepted = true;
            return;
        }
        switch (event.key) {
        case Qt.Key_Escape:
            controller.cancelConfirmation();
            break;
        case Qt.Key_Left:
        case Qt.Key_Right:
            selectedButton = event.key === Qt.Key_Left ? 1 : 0;
            (selectedButton === 0 ? confirmButton : cancelButton).forceActiveFocus(Qt.TabFocusReason);
            break;
        case Qt.Key_Up:
        case Qt.Key_Down:
            if (!link.visible)
                return;
            selectedButton = event.key === Qt.Key_Up ? 2 : 1;
            (selectedButton === 2 ? link : cancelButton).forceActiveFocus(Qt.TabFocusReason);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            activate(selectedButton);
            break;
        default:
            return;
        }
        event.accepted = true;
    }
    Column {
        id: content
        width: parent.width
        spacing: Theme.spacingL
        enabled: !root.busy
        StyledText {
            width: parent.width
            text: root.text.title
            textFormat: root.text.styled ? Text.StyledText : Text.PlainText
            font.pixelSize: Theme.fontSizeLarge
            font.weight: Theme.fontWeightMedium
            color: Theme.onSurface
            wrapMode: Text.Wrap
        }
        Column {
            width: parent.width
            StyledText {
                width: parent.width
                text: root.text.message
                textFormat: Text.PlainText
                color: Theme.onSurfaceVariant
                wrapMode: Text.Wrap
            }
            SharedWidgetTextButton {
                id: link
                visible: root.action === "app.command"
                text: root.action === "app.command" ? root.target.repository : ""
                flat: true
                link: true
                horizontalPadding: 0
                leftAlign: true
                KeyNavigation.tab: cancelButton
                onActiveFocusChanged: if (activeFocus)
                    root.selectedButton = 2
                onClicked: root.activate(2)
            }
        }
        Row {
            width: parent.width
            spacing: Theme.spacingS
            DButton {
                id: cancelButton
                width: (parent.width - parent.spacing) / 2
                maximumWidth: width
                buttonHeight: UiConstants.CONTROL_HEIGHT
                wrapText: true
                text: root.text.cancel
                variant: "tonal"
                KeyNavigation.tab: confirmButton
                onActiveFocusChanged: if (activeFocus)
                    root.selectedButton = 1
                onClicked: root.activate(1)
            }
            DButton {
                id: confirmButton
                width: (parent.width - parent.spacing) / 2
                maximumWidth: width
                buttonHeight: UiConstants.CONTROL_HEIGHT
                // A long answer wraps rather than losing its end.
                wrapText: true
                text: root.text.confirm
                variant: "filled"
                KeyNavigation.tab: link.visible ? link : cancelButton
                onActiveFocusChanged: if (activeFocus)
                    root.selectedButton = 0
                onClicked: root.activate(0)
            }
        }
    }
}
