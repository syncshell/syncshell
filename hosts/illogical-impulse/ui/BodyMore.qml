import QtQuick
import QtQuick.Layouts
import Quickshell

// Omarchy's More: a full-width disclosure, the Syncthing status word, errors
// per affected folder and the installation row. The footer's refresh
// rechecks errors, so there is no separate recheck button.
ColumnLayout {
    id: root
    required property var style
    required property var controller
    readonly property var service: controller.service
    readonly property bool fresh: service.online && service.connection.fresh
    readonly property var installation: service.installation || ({})
    readonly property string statusWord: controller.diagnosticRows.length ? "errors" : fresh ? "clean" : "unavailable"
    objectName: "diagnostics"
    spacing: 8
    SharedWidgetTextButton {
        objectName: "more"
        Layout.fillWidth: true
        style: root.style
        leftAlign: true
        text: root.controller.more ? "Less" : "More"
        trailingSymbol: root.controller.more ? "chevron-up" : "chevron-down"
        onClicked: root.controller.more = !root.controller.more
    }
    ColumnLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 8
        Layout.rightMargin: 8
        visible: root.controller.more
        spacing: 8
        RowLayout {
            objectName: "diagnostic-summary"
            // What the row says, for assistive tools and checks.
            readonly property string text: "Syncthing status " + root.statusWord + (root.fresh ? ""
                : root.controller.diagnosticRows.length ? ": Last reported errors" : ": current status unavailable")
            spacing: 8
            SharedWidgetCaption {
                style: root.style
                text: "Syncthing status"
            }
            SharedWidgetNativeText {
                style: root.style
                text: root.statusWord
                size: "caption"
                strong: true
                tone: root.statusWord === "errors" ? "danger" : root.statusWord === "clean" ? "success" : "muted"
            }
        }
        SharedWidgetCaption {
            style: root.style
            Layout.fillWidth: true
            visible: !root.fresh
            text: root.controller.diagnosticRows.length ? "Last reported errors; current status is unavailable." : "Current Syncthing status is unavailable."
        }
        Repeater {
            model: root.controller.diagnosticRows
            ColumnLayout {
                id: diagnostic
                required property var modelData
                objectName: "diagnostic-" + modelData.id
                Layout.fillWidth: true
                spacing: 2
                SharedWidgetCaption {
                    style: root.style
                    Layout.fillWidth: true
                    text: "affected: " + (diagnostic.modelData.path || diagnostic.modelData.id)
                    elide: Text.ElideLeft
                }
                SharedWidgetCaption {
                    style: root.style
                    Layout.fillWidth: true
                    muted: false
                    tone: "danger"
                    text: [diagnostic.modelData.reason].concat(diagnostic.modelData.errors.map(error =>
                        (error.path || "Folder") + ": " + (error.error || "Unknown error"))).filter(line => line !== "").join("\n")
                }
                SharedWidgetCaption {
                    objectName: "diagnostic-count-" + diagnostic.modelData.id
                    style: root.style
                    Layout.fillWidth: true
                    visible: diagnostic.modelData.shown < diagnostic.modelData.total
                    text: "Showing " + diagnostic.modelData.shown + " of " + diagnostic.modelData.total
                        + (root.fresh ? " current error" : " last reported error") + (diagnostic.modelData.total === 1 ? "" : "s") + ". Open Web UI for the full list."
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            SharedWidgetCaption {
                style: root.style
                text: "Installation"
            }
            SharedWidgetNativeSymbol {
                style: root.style
                name: "info"
                tone: root.installation.available ? "success" : "warning"
                SharedWidgetHoverHelp {
                    style: root.style
                    text: root.installation.available ? "Existing installation found: executable" : "Syncthing executable not found"
                }
            }
            SharedWidgetDetailLine {
                style: root.style
                muted: false
                text: root.installation.executablePath || "—"
                elide: Text.ElideMiddle
                tooltip: root.installation.executablePath || ""
            }
            SharedWidgetIconButton {
                objectName: "installation-help"
                style: root.style
                text: "Installation help"
                actionIcon: "help"
                help: "Open Syncthing installation\nand removal documentation"
                onClicked: Quickshell.execDetached(["xdg-open", "https://docs.syncthing.net/intro/getting-started.html"])
            }
        }
        SharedWidgetCaption {
            style: root.style
            Layout.fillWidth: true
            visible: !root.installation.available
            text: "Install Syncthing with your package manager."
        }
        SharedWidgetCaption {
            style: root.style
            Layout.fillWidth: true
            text: root.service.lifecycle.error || ""
            visible: text !== ""
            muted: false
            tone: "warning"
        }
        SharedWidgetCaption {
            style: root.style
            Layout.fillWidth: true
            visible: Object.values(root.service.truncation || {}).some(count => count > 0)
            text: "Some entries are omitted by the core's display limits. Open Web UI for the full list."
        }
    }
}
