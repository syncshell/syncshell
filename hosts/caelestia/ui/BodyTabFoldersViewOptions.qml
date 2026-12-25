pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components.controls
import "."
import "../models/PanelModel.js" as Model

// Omarchy's view options, inside the open list instead of a second popup.
ColumnLayout {
    id: root
    required property var controller
    readonly property var groups: ["ready", "active", "errors", "paused", "unknown"]
    readonly property var selected: controller ? controller.view.filters : []
    readonly property int count: groups.filter(g => selected.includes(g)).length
    signal closed
    function focusFirst() {
        Qt.callLater(() => filters.itemAt(0)?.forceActiveFocus());
    }
    spacing: Tokens.spacing.small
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
    SharedWidgetCaption {
        text: "View options"
    }
    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: Tokens.spacing.small
        rowSpacing: Tokens.spacing.extraSmall
        Repeater {
            id: filters
            model: [
                {
                    value: "all",
                    label: "All",
                    help: "Show every folder"
                },
                {
                    value: "ready",
                    label: "Ready",
                    help: "Synced or newly linked"
                },
                {
                    value: "active",
                    label: "Active",
                    help: "Currently syncing or scanning"
                },
                {
                    value: "errors",
                    label: "Errors",
                    help: "Needs attention"
                },
                {
                    value: "paused",
                    label: "Paused",
                    help: "Syncing is paused"
                },
                {
                    value: "unknown",
                    label: "Unknown",
                    help: "Current status is unavailable"
                }
            ]
            SharedWidgetTextButton {
                required property var modelData
                Layout.fillWidth: true
                // Not in the model: a new one would take the focus away.
                caption: modelData.value === "all" && root.count > 0 && root.count < root.groups.length ? "All (mixed)" : modelData.label
                help: modelData.help
                isToggle: true
                type: TextButton.Tonal
                checked: modelData.value === "all" ? root.count === root.groups.length : root.selected.includes(modelData.value)
                onClicked: root.controller.update({
                    filters: modelData.value === "all" ? (root.count === root.groups.length ? [] : root.groups.slice()) : Model.toggle(root.selected, modelData.value)
                })
            }
        }
    }
    SharedWidgetCaption {
        text: "Sort"
    }
    Repeater {
        model: [
            {
                value: "name",
                label: "Name A-Z",
                help: "Sort folder names alphabetically"
            },
            {
                value: "active",
                label: "Active first",
                help: "Put syncing and scanning folders first"
            },
            {
                value: "errors",
                label: "Errors first",
                help: "Put folders needing attention first"
            }
        ]
        SharedWidgetTextButton {
            required property var modelData
            Layout.fillWidth: true
            caption: modelData.label
            help: modelData.help
            isToggle: true
            type: TextButton.Tonal
            checked: !!root.controller && root.controller.view.sort === modelData.value
            onClicked: root.controller.update({
                sort: modelData.value
            })
        }
    }
    SharedWidgetTextButton {
        Layout.alignment: Qt.AlignRight
        caption: "Reset defaults"
        help: "Show all folders\nand sort by name"
        onClicked: root.controller.update({
            filters: root.groups.slice(),
            sort: "name"
        })
    }
}
