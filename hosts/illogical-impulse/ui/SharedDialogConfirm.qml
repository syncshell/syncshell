import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    required property var style
    required property var controller
    spacing: style.spacing
    SharedWidgetNativeText {
        style: root.style
        Layout.fillWidth: true
        format: Text.StyledText
        text: root.controller.confirmation ? root.controller.confirmation.title : ""
    }
    SharedWidgetNativeText {
        style: root.style
        Layout.fillWidth: true
        // About an empty line: the question has no title above it.
        Layout.topMargin: root.style.spacing
        text: root.controller.confirmation ? root.controller.confirmation.detail : ""
    }
    // The safe answer is preselected. No red: no question deletes a file.
    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: root.style.spacing
        spacing: root.style.spacing
        uniformCellSizes: true
        layoutDirection: root.style.actionLeft ? Qt.LeftToRight : Qt.RightToLeft
        SharedWidgetTextButton {
            objectName: "confirmation-submit"
            Layout.fillWidth: true
            style: root.style
            fill: "accent"
            text: root.controller.confirmation ? root.controller.confirmation.confirm : ""
            enabled: !root.controller.blocked
            busy: root.controller.pending
            onClicked: root.controller.acceptConfirmation(false)
        }
        SharedWidgetTextButton {
            id: cancel
            objectName: "confirmation-cancel"
            Layout.fillWidth: true
            style: root.style
            fill: "tonal"
            text: root.controller.confirmation ? root.controller.confirmation.cancel : ""
            enabled: !root.controller.pending
            onClicked: root.controller.cancelConfirmation()
        }
    }
    Component.onCompleted: Qt.callLater(cancel.focusControl)
    Connections {
        target: root.controller
        function onFocusRequested(key) {
            if (key === "cancel-confirm")
                cancel.focusControl();
        }
    }
}
