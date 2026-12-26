pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services
import "."
import "../models/PanelModel.js" as Model
import "../../../shared/Paths.js" as Paths

// Omarchy's outlined folder card on the shared template: the activity line,
// meta and path beside the folder action.
SharedWidgetCard {
    id: root
    required property var controller
    readonly property var folder: controller.folder
    icon: "folder"
    title: folder ? Model.label(folder) : "No folder selected"
    titleHelp: folder?.path ? "Open " + folder.path : "Folder unavailable"
    titleEnabled: !!folder?.path
    idValue: folder ? folder.id : ""
    idHelp: "Copy folder ID"
    stateCaption: folder ? controller.folderStatus(folder) : ""
    stateColour: Model.statusColour(Colours.palette, Model.folderStateRole(stateCaption))
    stateHelp: Model.stateHelp(stateCaption)
    onTitleClicked: Qt.openUrlExternally(Model.fileUrl(Paths.resolveFolderPath(folder.path, controller.service.homePath)))
    onIdCopied: controller.showNotice("Folder ID copied", 5000)
    BodyTabFoldersCardActivity {
        controller: root.controller
        folder: root.folder
    }
    StyledText {
        Layout.fillWidth: true
        // Empty rows stay as placeholders, so the card never reflows.
        opacity: root.folder ? 1 : 0
        text: Model.folderMeta(root.folder, root.controller.fresh, root.controller.service.localDeviceId, root.controller.rescanning(root.folder))
        textFormat: Text.PlainText
        color: Model.hasErrors(root.folder) ? Model.statusColour(Colours.palette, "error") : Colours.palette.m3onSurfaceVariant
        font: Tokens.font.label.medium
        elide: Text.ElideRight
        // The whole error on hover, as in Dux, instead of a taller card.
        SharedWidgetToolTip {
            visible: metaHover.hovered && !!text
            text: Model.errorDetails(root.folder)
        }
        HoverHandler {
            id: metaHover
        }
    }
    SharedWidgetDetailLine {
        text: root.folder?.path || " "
        elide: Text.ElideLeft
    }
    action: SharedWidgetTextButton {
        readonly property bool paused: !!root.folder?.paused
        icon: paused ? "delete" : "refresh"
        caption: paused ? "Forget" : "Rescan"
        implicitWidth: root.sideWidth
        busyCaption: paused ? "Forgetting..." : "Rescanning..."
        busy: root.controller.rescanning(root.folder)
        help: paused ? "Remove only this unlinked Syncthing configuration" : "Rescan this folder for local changes"
        disabled: !root.folder || !root.controller.fresh || root.controller.busy
        onClicked: {
            if (!paused)
                root.controller.service.rescanFolder(root.folder.id);
            else
                root.controller.requestConfirmation("folder.forget", {
                    folderId: root.folder.id
                }, {
                    name: Model.label(root.folder),
                    id: root.folder.id,
                    marker: root.folder.markerName
                });
        }
    }
}
