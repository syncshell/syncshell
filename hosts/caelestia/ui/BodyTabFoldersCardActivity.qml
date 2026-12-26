import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.services
import "../models/PanelModel.js" as Model

// Omarchy's activity line: "File syncing", dots that count to three and
// start over, then the file. The dots keep their width, so the file stays put.
RowLayout {
    id: root
    required property var controller
    required property var folder
    readonly property var activity: root.controller.service ? root.controller.service.currentActivity || ({}) : ({})
    readonly property string detail: root.controller.folderActivity(root.folder) ? String(activity.detail || "") : ""
    property int frame: 0
    Layout.fillWidth: true
    // A placeholder line, as on Omarchy: a sync never resizes the card.
    opacity: detail !== "" ? 1 : 0
    spacing: 0
    StyledText {
        text: "File syncing"
        textFormat: Text.PlainText
        font: Tokens.font.label.medium
        color: Model.statusColour(Colours.palette, Model.activityRole(""))
    }
    Item {
        implicitWidth: dotsProbe.implicitWidth
        implicitHeight: dotsProbe.implicitHeight
        StyledText {
            text: ["", ".", "..", "..."][root.frame]
            textFormat: Text.PlainText
            font: Tokens.font.label.medium
            color: Model.statusColour(Colours.palette, Model.activityRole(""))
        }
        StyledText {
            id: dotsProbe
            visible: false
            text: "..."
            font: Tokens.font.label.medium
        }
    }
    StyledText {
        Layout.fillWidth: true
        text: " " + root.detail
        textFormat: Text.PlainText
        elide: Text.ElideMiddle
        maximumLineCount: 1
        font: Tokens.font.label.medium
        color: Model.statusColour(Colours.palette, Model.activityRole(root.activity.action || ""))
    }
    Timer {
        interval: 500
        repeat: true
        running: root.detail !== ""
        onTriggered: root.frame = (root.frame + 1) % 4
    }
}
