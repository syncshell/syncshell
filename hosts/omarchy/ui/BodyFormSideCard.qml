import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Popup {
    id: root

    required property Item panel
    required property Item trigger
    property bool shown: false
    // A question about the form lies over the panel, so outside the form.
    property bool questionOpen: false

    parent: trigger
    x: {
        // track relative movement so the popup stays current
        // qmllint disable confusing-expression-statement
        positionWatcher.transform;
        // qmllint enable confusing-expression-statement
        const left = panel.mapToItem(trigger, 0, 0).x;
        // With the bar at the left the room is on the panel's other side. The
        // anchor starts at the left frame, one padding outside the content.
        return panel.mapToItem(null, 0, 0).x < width + leftMargin ? left + panel.width - 2 * panel.x : left - width;
    }
    y: 0
    width: panel.width
    margins: Style.space(8)
    bottomMargin: Math.max(Style.space(8), panel.QsWindow.window?.barBelow || 0)
    padding: Style.space(8)
    focus: true
    closePolicy: questionOpen ? Popup.CloseOnEscape : Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent

    // Closing resets the form state after its visibility binding settles.
    Binding {
        target: root
        property: "visible"
        value: root.shown && root.panel.visible
        delayed: true
    }

    TransformWatcher {
        id: positionWatcher
        a: root.panel
        b: root.trigger
    }

    background: BorderSurface {
        borderSpec: Border.surfaceSpec("popups", "border", Commons.Color.popups.border, Math.max(1, Style.space(2)))
        color: Commons.Color.popups.background
        radius: Style.cornerRadius

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }
    }
}
