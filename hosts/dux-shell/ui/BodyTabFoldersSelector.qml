import QtQuick
import qs.Common
import "../models/PanelModel.js" as Model

SharedWidgetDropdown {
    id: root
    required property var controller
    searchOwner: controller
    searchKey: "folderSearch"
    totalCount: controller.service ? controller.service.folders.length : 0
    options: controller.folderOptions
    value: controller.selectedFolderId
    // An open list does not outlive the last folder.
    onTotalCountChanged: if (totalCount === 0)
        opened = false
    placeholder: controller.folder ? Model.folderName(controller.folder) : "No matching folders"
    onSelected: value => controller.selectedFolderId = value
    // The Material twin of Omarchy's sliders.
    accessory: Component {
        SharedWidgetIconButton {
            iconName: "tune"
            help: "Filter and sort folders"
            checked: root.detailsOpen || root.controller.groups.length < 5 || root.controller.sort !== "name"
            onClicked: root.detailsOpen = !root.detailsOpen
        }
    }
    details: Component {
        BodyTabFoldersViewOptions {
            controller: root.controller
        }
    }
}
