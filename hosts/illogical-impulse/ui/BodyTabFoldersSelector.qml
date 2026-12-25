import QtQuick

SharedWidgetDropdown {
    id: root
    selectorKey: "folder"
    options: controller.folderRows
    searchable: true
    totalCount: (controller.service.folders || []).length
    selectedId: controller.folderId
    label: controller.folder ? controller.folder.label || controller.folder.path : "Choose folder"
    help: "Select a configured folder,\nincluding unshared folders"
    onChosen: id => controller.folderId = id
    headerAccessory: Component {
        SharedWidgetIconButton {
            objectName: "folder-view-options"
            style: root.style
            text: "Filter and sort folders"
            actionIcon: "filter"
            // Marked while folders may be hidden or in another order.
            selected: root.controller.viewOptionsOpen || root.controller.groups.length !== 5 || root.controller.sort !== "name"
            help: "Filter and sort folders"
            onClicked: root.controller.viewOptionsOpen = !root.controller.viewOptionsOpen
        }
    }
    optionsContent: Component { BodyTabFoldersViewOptions { style: root.style; controller: root.controller } }
}
