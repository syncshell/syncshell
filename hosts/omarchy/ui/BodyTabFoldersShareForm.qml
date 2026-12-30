import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../../../shared/Sharing.js" as Sharing

Item {
    id: root

    property var controller
    property var syncthing
    property color foreground: Commons.Color.foreground
    property color urgent: Commons.Color.urgent
    required property color warning
    property string fontFamily: Style.font.family
    property var draftDeviceIds: []
    property var originalDeviceIds: []
    property string draftFolderId: ""
    property bool submitting: false
    readonly property var folder: controller ? controller.currentFolderRow : null
    readonly property bool popupOpen: devicePicker.popupOpen

    function memberIds() {
        var ids = [];
        var members = folder && folder.devices ? folder.devices : [];
        for (let i = 0; i < members.length; i++) {
            let id = String((members[i] || {}).deviceID || "");
            if (id && id !== syncthing.localDeviceId)
                ids.push(id);
        }
        return ids;
    }

    function resetDraft() {
        draftFolderId = folder ? String(folder.id || "") : "";
        originalDeviceIds = memberIds();
        draftDeviceIds = originalDeviceIds.slice();
    }

    function reconcile() {
        if (!visible)
            return;
        if ((folder ? String(folder.id || "") : "") !== draftFolderId) {
            resetDraft();
        } else if (folder && !submitting) {
            var members = memberIds();
            draftDeviceIds = Sharing.merged(draftDeviceIds, originalDeviceIds, members);
            originalDeviceIds = members;
        }
    }

    function focusFirst() {
        devicePicker.focusTrigger();
    }

    function closePopups() {
        devicePicker.close();
    }

    onVisibleChanged: if (visible)
        resetDraft()
    onFolderChanged: reconcile()

    width: parent ? parent.width : implicitWidth
    implicitHeight: content.implicitHeight + Style.space(8)

    Connections {
        target: root.syncthing
        function onFolderMutationNoticeChanged() {
            if (!root.submitting || !root.syncthing.folderMutationNotice)
                return;
            root.submitting = false;
            root.controller.folderShareOpen = false;
        }
        function onFolderMutationErrorChanged() {
            if (root.syncthing.folderMutationError)
                root.submitting = false;
        }
    }

    Column {
        id: content
        anchors.fill: parent
        anchors.margins: Style.space(8)
        anchors.topMargin: 0
        spacing: Style.space(6)

        BodyFormHeader {
            title: "SHARE " + String(root.folder && root.folder.label || "FOLDER")
            foreground: root.foreground
            cancelColor: root.urgent
            fontFamily: root.fontFamily
            cancelEnabled: !root.submitting
            onCanceled: root.controller.folderShareOpen = false
        }

        SharedWidgetCaption {
            visible: root.controller.deviceOptions().length === 0
            width: parent.width
            text: "No remote devices available. Add one in the Devices tab."
            color: root.warning
            fontFamily: root.fontFamily
            wrapMode: Text.WordWrap
        }

        SharedWidgetMultiSelect {
            id: devicePicker
            visible: options.length > 0
            width: parent.width
            label: "Share with devices"
            values: root.draftDeviceIds
            options: root.controller.deviceOptions()
            noSelectionText: "Local only"
            placeholderText: "Find a device..."
            foreground: root.foreground
            fontFamily: root.fontFamily
            onChanged: function (values) {
                root.draftDeviceIds = values;
            }
        }

        Button {
            focusable: true
            visible: root.controller.deviceOptions().length > 0
            width: parent.width
            text: root.submitting ? "SAVING..." : "SAVE SHARING"
            bordered: true
            foreground: root.foreground
            fontFamily: root.fontFamily
            enabled: root.syncthing && root.syncthing.online && !root.submitting && !root.syncthing.folderMutationBusy && root.folder
            onClicked: {
                root.submitting = root.syncthing.setFolderSharing(root.folder.id, root.draftDeviceIds);
            }
        }
    }
}
