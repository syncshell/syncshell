import QtQuick
import qs.modules.common
import qs.modules.common.widgets

// ii's toolbar field in a form: there the fill is too close to the panel's, so
// it has the outline of a Material text field.
ToolbarTextField {
    id: root
    selectByMouse: true
    background: Rectangle {
        color: "transparent"
        radius: Appearance.rounding.small
        border.width: root.activeFocus ? 2 : 1
        border.color: root.activeFocus ? Appearance.colors.colPrimary : Appearance.colors.colOutline
    }
}
