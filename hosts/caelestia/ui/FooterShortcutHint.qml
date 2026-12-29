import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.services
import "../models/PanelModel.js" as Model

// Keys in the warning color, as in the Omarchy footer. The buttons above carry
// their own: w, t and g.
Item {
    id: root

    required property var service
    // Only s works before Syncthing is installed.
    readonly property bool syncthingMissing: Model.syncthingMissing(service)
    readonly property var shortcuts: [["r", "escan"], ["p", "ause/continue"], ["s", "ettings"]]

    Layout.alignment: Qt.AlignHCenter
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    Row {
        id: row

        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Tokens.spacing.medium

        Repeater {
            model: root.shortcuts

            Row {
                id: shortcut

                required property var modelData

                StyledText {
                    objectName: "shortcutKey"
                    text: "[" + shortcut.modelData[0] + "]"
                    textFormat: Text.PlainText
                    // Omarchy's footer spacing.
                    font: Tokens.font.label.builders.small.letterSpacing(0.8).build()
                    color: root.syncthingMissing && shortcut.modelData[0] !== "s" ? Colours.palette.m3onSurfaceVariant : Model.WARNING
                }

                StyledText {
                    text: shortcut.modelData[1]
                    textFormat: Text.PlainText
                    // Omarchy's footer spacing.
                    font: Tokens.font.label.builders.small.letterSpacing(0.8).build()
                    color: Colours.palette.m3onSurfaceVariant
                }
            }
        }
    }
}
