import QtQuick
import QtQuick.Layouts
import "../models/PanelModel.js" as Model

// Omarchy's view options, over the open list: checkboxes for what is shown,
// radio buttons for the one order.
ColumnLayout {
    id: root
    required property var style
    required property var controller
    // Low enough for the window to fit below its button in the smallest panel.
    readonly property int rowHeight: style.family === "waffle" ? 24 : 26
    readonly property var allGroups: ["ready", "active", "errors", "paused", "unknown"]
    spacing: style.family === "waffle" ? 2 : 4
    component Choice: SharedWidgetTextButton {
        style: root.style
        leftAlign: true
        compact: true
        Layout.fillWidth: true
        Layout.preferredHeight: root.rowHeight
    }
    component Rule: Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: root.style.outline
    }
    component Section: SharedWidgetCaption {
        style: root.style
        Layout.leftMargin: 8
    }
    Section { text: "View options" }
    GridLayout {
        columns: 2
        uniformCellWidths: true
        columnSpacing: 0
        rowSpacing: 0
        Layout.fillWidth: true
        Layout.minimumWidth: 250
        Repeater {
            model: ["all"].concat(root.allGroups)
            Choice {
                required property string modelData
                objectName: "group-" + modelData
                selectionState: modelData !== "all" ? (root.controller.groups.indexOf(modelData) >= 0 ? "checked" : "empty")
                    : root.controller.groups.length === 5 ? "checked" : root.controller.groups.length > 0 ? "mixed" : "empty"
                text: modelData[0].toUpperCase() + modelData.slice(1)
                help: ({all: "Show every folder", ready: "Synced or newly linked", active: "Currently syncing or scanning",
                    errors: "Needs attention", paused: "Syncing is paused", unknown: "Current status is unavailable"})[modelData]
                onClicked: root.controller.groups = modelData === "all"
                    ? (root.controller.groups.length === 5 ? [] : root.allGroups.slice())
                    : Model.toggle(root.controller.groups, modelData)
            }
        }
    }
    Rule {}
    Section { text: "Sort" }
    ColumnLayout {
        spacing: 0
        Layout.fillWidth: true
        Repeater {
            model: [{id: "name", label: "Name A-Z", help: "Sort folder names alphabetically"},
                {id: "active", label: "Active first", help: "Put syncing and scanning folders first"},
                {id: "errors", label: "Errors first", help: "Put folders needing attention first"}]
            Choice {
                required property var modelData
                objectName: "sort-" + modelData.id
                selectionState: root.controller.sort === modelData.id ? "radio-checked" : "radio"
                text: modelData.label
                help: modelData.help
                onClicked: root.controller.sort = modelData.id
            }
        }
    }
    Rule {}
    SharedWidgetTextButton {
        objectName: "reset-view"
        Layout.alignment: Qt.AlignRight
        Layout.preferredHeight: root.rowHeight
        style: root.style
        size: "secondary"
        compact: true
        text: "Reset defaults"
        help: "Show all folders\nand sort by name"
        onClicked: root.controller.resetView()
    }
}
