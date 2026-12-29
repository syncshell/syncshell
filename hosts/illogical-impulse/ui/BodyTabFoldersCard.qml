import QtQuick
import QtQuick.Layouts
import Quickshell
import "../models/PanelModel.js" as Model
import "../../../shared/Paths.js" as Paths

// Omarchy's folder card: name, copy, state chip; activity, detail and path
// rows beside Rescan, or Forget once the folder is unlinked.
SharedWidgetCard {
    id: root
    required property var folder
    readonly property var service: controller.service
    readonly property bool fresh: service.online && service.connection.fresh
    readonly property bool rescanning: service.busy && service._actionName === "folder.rescan" && service._actionTargetId === folder.id
    readonly property bool paused: folder.paused === true
    readonly property bool errors: Model.hasErrors(folder)

    icon: "folder"
    title: Model.folderName(folder)
    titleHelp: folder.path ? "Open " + folder.path : "Folder unavailable"
    titleEnabled: !!folder.path
    onTitleClicked: Quickshell.execDetached(["xdg-open", Paths.resolveFolderPath(folder.path, service.homePath)])
    idValue: folder.id
    idNotice: "Folder ID copied"
    idHelp: "Copy folder ID"
    stateText: controller.folderState(folder)
    stateRole: Model.folderStateRole(stateText)
    actionName: paused ? "forget" : "rescan"
    actionText: paused ? "Forget" : "Rescan"
    actionBusyText: paused ? "Forgetting" : "Rescanning"
    actionTone: paused ? "danger" : "foreground"
    actionHelp: paused ? "Remove only this unlinked Syncthing configuration" : "Rescan this folder for local changes"
    actionBusy: rescanning || service.busy && service._actionName === "folder.forget" && service._actionTargetId === folder.id
    actionEnabled: fresh && !controller.blocked
    onActionClicked: source => {
        if (!paused) {
            service.rescanFolder(folder.id);
            return;
        }
        controller.rememberTrigger(source);
        controller.requestConfirmation("folder.forget", {folderId: folder.id},
            {name: Model.listName(folder, controller.service.folders), id: folder.id, marker: folder.markerName});
    }

    BodyTabFoldersCardActivity {
        Layout.fillWidth: true
        style: root.style
        service: root.service
        folderId: root.folder.id
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 4
        SharedWidgetDetailLine {
            id: meta
            style: root.style
            text: Model.folderMeta(root.folder, root.fresh, root.service.localDeviceId, root.rescanning)
            tone: root.errors ? "danger" : "foreground"
            muted: !root.errors
            // An error shares the line with its pointer to More, so it is whole on hover.
            tooltip: root.errors ? text : ""
        }
        SharedWidgetTextButton {
            objectName: "folder-errors"
            visible: root.errors
            style: root.style
            // As low as the line it stands in.
            Layout.preferredHeight: meta.implicitHeight
            compact: true
            compactPadding: 0
            size: "caption"
            tone: "danger"
            text: '(see "More" below)'
            help: "Show folder errors"
            onClicked: {
                if (root.controller.more)
                    root.controller.more = false;
                else
                    root.controller.showDiagnostics(root.folder.id);
            }
        }
    }
    SharedWidgetDetailLine {
        style: root.style
        text: root.folder.path || ""
        elide: Text.ElideLeft
        tooltip: text
    }
}
