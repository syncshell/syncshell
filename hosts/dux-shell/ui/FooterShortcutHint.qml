import QtQuick
import QtQuick.Layouts
import qs.Common
import qs.DCommon.Widgets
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
        spacing: Theme.spacingM

        Repeater {
            model: root.shortcuts

            Row {
                id: shortcut

                required property var modelData

                StyledText {
                    objectName: "shortcutKey"
                    text: "[" + shortcut.modelData[0] + "]"
                    textFormat: Text.PlainText
                    font.pixelSize: Theme.fontSizeSmall
                    // Omarchy's footer spacing.
                    font.letterSpacing: 0.8
                    color: root.syncthingMissing && shortcut.modelData[0] !== "s" ? Theme.onSurfaceVariant : Theme.warning
                }

                StyledText {
                    text: shortcut.modelData[1]
                    textFormat: Text.PlainText
                    font.pixelSize: Theme.fontSizeSmall
                    // Omarchy's footer spacing.
                    font.letterSpacing: 0.8
                    color: Theme.onSurfaceVariant
                }
            }
        }
    }
}
