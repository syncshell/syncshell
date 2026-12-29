import QtQuick
import QtQuick.Layouts
import "../models/PanelModel.js" as Model

// Omarchy's footer hint: keys in the warning colour, the rest muted. The
// buttons above carry their own: w, t and g.
Item {
    id: root
    required property var style
    required property var service
    // Only s works before Syncthing is installed.
    readonly property bool syncthingMissing: Model.syncthingMissing(service)
    readonly property var shortcuts: [["r", "escan"], ["p", "ause/continue"], ["s", "ettings"]]
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    Row {
        id: row
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 12
        Repeater {
            model: root.shortcuts
            Row {
                id: shortcut
                required property var modelData
                SharedWidgetNativeText {
                    objectName: "shortcut-key"
                    style: root.style
                    text: "[" + shortcut.modelData[0] + "]"
                    tone: root.syncthingMissing && shortcut.modelData[0] !== "s" ? "muted" : "warning"
                    size: "caption"
                    strong: true
                }
                SharedWidgetCaption {
                    style: root.style
                    text: shortcut.modelData[1]
                }
            }
        }
    }
}
