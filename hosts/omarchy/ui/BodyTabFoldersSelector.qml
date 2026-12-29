pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons

SharedWidgetDropdown {
    id: root

    required property var controller
    readonly property var currentFolder: controller.currentFolderRow

    showLabel: false
    searchable: true
    interactive: controller.folderRows.length > (currentFolder ? 1 : 0)
    rowHeight: Style.spacing.controlHeight
    value: controller.currentFolderId
    displayText: currentFolder ? controller.folderDisplayLabel(controller.currentFolderId) : "Select a folder"
    options: controller.folderViewOptions()
    helpText: "Select a configured folder,\nincluding unshared folders"
    searchHeaderAccessory: Component {
        BodyTabFoldersViewOptions {
            controller: root.controller
            resultCount: root.matchingOptions.length
            totalCount: root.controller.folderRows.length
            foreground: root.foreground
            fontFamily: root.fontFamily
            onClosed: {
                root.controller.persistFolderView();
                root.focusResults();
            }
        }
    }
    onChanged: function (value) {
        controller.currentFolderId = value;
    }
    onVisibleChanged: if (!visible)
        close()
}
