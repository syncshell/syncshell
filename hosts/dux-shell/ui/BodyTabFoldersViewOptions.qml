import QtQuick
import QtQuick.Layouts
import qs.Common

// Omarchy's view options, over the open list: checkboxes for what is shown,
// radio buttons for the one order.
ColumnLayout {
    id: root
    required property var controller
    readonly property bool all: controller.groups.length === 5
    spacing: Theme.spacingXS

    component Rule: Rectangle {
        Layout.fillWidth: true
        implicitHeight: Theme.outlineWidth
        color: Theme.outlineVariant
    }
    component Section: SharedWidgetCaption {
        Layout.leftMargin: Theme.spacingS
        font.weight: Font.Medium
    }

    Section {
        text: "View options"
    }
    GridLayout {
        Layout.fillWidth: true
        columns: 2
        uniformCellWidths: true
        columnSpacing: 0
        rowSpacing: 0
        SharedWidgetChoice {
            Layout.fillWidth: true
            text: "All"
            help: "Show every folder"
            checked: root.all
            mixed: !root.all && root.controller.groups.length > 0
            onActivated: root.controller.groups = root.all ? [] : ["ready", "active", "errors", "paused", "unknown"]
        }
        Repeater {
            model: [["ready", "Ready", "Synced or newly linked"], ["active", "Active", "Currently syncing or scanning"], ["errors", "Errors", "Needs attention"], ["paused", "Paused", "Syncing is paused"], ["unknown", "Unknown", "Current status is unavailable"]]
            SharedWidgetChoice {
                required property var modelData
                Layout.fillWidth: true
                text: modelData[1]
                help: modelData[2]
                checked: root.controller.groups.indexOf(modelData[0]) >= 0
                onActivated: root.controller.toggleGroup(modelData[0])
            }
        }
    }
    Rule {}
    Section {
        text: "Sort"
    }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0
        Repeater {
            model: [["name", "Name A-Z", "Sort folder names alphabetically"], ["active", "Active first", "Put syncing and scanning folders first"], ["errors", "Errors first", "Put folders needing attention first"]]
            SharedWidgetChoice {
                required property var modelData
                Layout.fillWidth: true
                radio: true
                text: modelData[1]
                help: modelData[2]
                checked: root.controller.sort === modelData[0]
                onActivated: root.controller.sort = modelData[0]
            }
        }
    }
    Rule {}
    SharedWidgetTextButton {
        Layout.alignment: Qt.AlignRight
        controlHeight: 24
        fontSize: Theme.fontSizeSmall
        text: "Reset defaults"
        help: "Show all folders\nand sort by name"
        onClicked: root.controller.resetFilters()
    }
}
