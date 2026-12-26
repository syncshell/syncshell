pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.services
import "."
import "../models/PanelModel.js" as Model

// Omarchy's view options, over the open list: checkboxes for what is shown,
// radio buttons for the one order.
ColumnLayout {
    id: root
    required property var controller
    readonly property var groups: ["ready", "active", "errors", "paused", "unknown"]
    readonly property var selected: controller ? controller.view.filters : []
    readonly property int count: groups.filter(g => selected.includes(g)).length
    readonly property bool all: count === groups.length
    signal closed
    function focusFirst() {
        Qt.callLater(() => allChoice.forceActiveFocus());
    }
    spacing: Tokens.spacing.extraSmall
    Keys.onPressed: event => {
        const key = event.text.toLowerCase(), current = root.Window.activeFocusItem;
        if (event.key === Qt.Key_Escape || key === "q")
            closed();
        else if (current && ([Qt.Key_Down, Qt.Key_Right].includes(event.key) || ["j", "l"].includes(key)))
            current.nextItemInFocusChain(true).forceActiveFocus();
        else if (current && ([Qt.Key_Up, Qt.Key_Left].includes(event.key) || ["k", "h"].includes(key)))
            current.nextItemInFocusChain(false).forceActiveFocus();
        event.accepted = true;
    }
    component Rule: StyledRect {
        Layout.fillWidth: true
        implicitHeight: 1
        color: Colours.palette.m3outlineVariant
    }
    component Section: SharedWidgetCaption {
        Layout.leftMargin: Tokens.padding.small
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
            id: allChoice
            Layout.fillWidth: true
            text: "All"
            help: "Show every folder"
            checked: root.all
            mixed: !root.all && root.count > 0
            onActivated: root.controller.update({
                filters: root.all ? [] : root.groups.slice()
            })
        }
        Repeater {
            model: [["ready", "Ready", "Synced or newly linked"], ["active", "Active", "Currently syncing or scanning"], ["errors", "Errors", "Needs attention"], ["paused", "Paused", "Syncing is paused"], ["unknown", "Unknown", "Current status is unavailable"]]
            SharedWidgetChoice {
                required property var modelData
                Layout.fillWidth: true
                text: modelData[1]
                help: modelData[2]
                checked: root.selected.includes(modelData[0])
                onActivated: root.controller.update({
                    filters: Model.toggle(root.selected, modelData[0])
                })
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
                checked: !!root.controller && root.controller.view.sort === modelData[0]
                onActivated: root.controller.update({
                    sort: modelData[0]
                })
            }
        }
    }
    Rule {}
    SharedWidgetTextButton {
        Layout.alignment: Qt.AlignRight
        Layout.topMargin: Tokens.spacing.extraSmall
        verticalPadding: Tokens.padding.extraSmall
        caption: "Reset defaults"
        help: "Show all folders\nand sort by name"
        onClicked: root.controller.update({
            filters: root.groups.slice(),
            sort: "name"
        })
    }
}
