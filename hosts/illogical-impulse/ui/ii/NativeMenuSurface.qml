import QtQuick
import qs.modules.common
import qs.modules.common.widgets

// ii's combo box menu. That one floats over windows; this one lies on its own
// panel, so an outline marks it.
Item {
    StyledRectangularShadow {
        target: pane
    }
    Rectangle {
        id: pane
        anchors.fill: parent
        radius: Appearance.rounding.normal
        color: Appearance.m3colors.m3surfaceContainerHigh
        border.width: 1
        border.color: Appearance.colors.colOutline
    }
}
