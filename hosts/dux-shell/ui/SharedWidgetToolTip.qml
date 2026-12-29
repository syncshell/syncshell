import QtQuick
import qs.DCommon.Widgets

// Dux's own tooltip for things that are no button.
Item {
    id: root
    property string text: ""
    HoverHandler {
        id: hover
        onHoveredChanged: hovered ? tip.schedule() : tip.dismiss()
    }
    DTooltipHost {
        id: tip
        text: root.text || null
        // One line stays one line; only a list of errors may wrap.
        multiline: root.text.indexOf("\n") >= 0 || root.text.length > 60
        target: root
    }
}
