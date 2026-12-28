import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Common
import qs.Services
import "../models/PanelModel.js" as Model
import "../../../shared/Paths.js" as Paths

SharedWidgetCard {
    id: root
    required property var controller
    readonly property var folder: controller.folder
    readonly property bool paused: !!folder && folder.paused
    readonly property bool errors: Model.hasErrors(folder)

    iconName: "folder"
    title: folder ? Model.folderName(folder) : "No folder selected"
    titleHelp: folder && folder.path ? "Open " + folder.path : "Folder unavailable"
    titleEnabled: !!folder && !!folder.path
    // `dms open` always asks which program; this takes the file manager, as Dux
    // itself does. Older versions lack it.
    onTitleClicked: {
        var path = Paths.resolveFolderPath(folder.path, controller.service.homePath);
        if (typeof SessionService.openPath === "function")
            SessionService.openPath(path);
        else
            Quickshell.execDetached(["xdg-open", path]);
    }
    idValue: folder ? folder.id : ""
    idHelp: "Copy folder ID"
    onIdCopied: controller.showNotice("Folder ID copied", 5000)
    stateText: folder ? controller.folderStatus(folder) : ""
    stateColor: Theme[Model.folderStateRole(stateText)]
    actionIcon: paused ? "delete" : "refresh"
    actionText: paused ? "Forget" : "Rescan"
    actionBusyText: paused ? "Forgetting" : "Rescanning"
    actionHelp: paused ? "Remove only this unlinked Syncthing configuration" : "Rescan this folder for local changes"
    actionBusy: controller.rescanning(folder) || controller.pendingAction === "folder.forget"
    actionEnabled: !!folder && controller.fresh && !controller.busy
    onActionClicked: {
        if (paused)
            controller.requestConfirmation("folder.forget", folder, this);
        else
            controller.service.rescanFolder(folder.id);
    }

    BodyTabFoldersCardActivity {
        Layout.fillWidth: true
        service: root.controller.service
        folderId: root.folder ? root.folder.id : ""
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacingXS
        SharedWidgetDetailLine {
            text: Model.folderMeta(root.folder, root.controller.fresh, root.controller.service ? root.controller.service.localDeviceId : "", root.controller.rescanning(root.folder))
            color: root.errors ? Theme.error : Theme.onSurfaceVariant
            // An error shares the line with the hint below, so its whole text is on hover.
            tooltip: root.errors
        }
        SharedWidgetTextButton {
            // Inside a fixed-height line: hiding it moves nothing vertically.
            visible: root.errors
            flat: true
            controlHeight: Theme.fontSizeSmall + 4
            fontSize: Theme.fontSizeSmall
            textColor: Theme.error
            horizontalPadding: 0
            text: '(see "More" below)'
            help: "Show folder errors"
            onClicked: root.controller.moreOpen = !root.controller.moreOpen
        }
    }
    SharedWidgetDetailLine {
        text: root.folder ? root.folder.path || "" : ""
        elide: Text.ElideLeft
        tooltip: true
    }
}
