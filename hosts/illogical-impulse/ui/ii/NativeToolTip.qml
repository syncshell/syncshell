import QtQuick
import QtQuick.Window
import qs.modules.common
import qs.modules.common.widgets

StyledToolTip {
    id: root
    // As wide as its text; it wraps only at the window's edge.
    width: Math.min(implicitWidth, (parent && parent.Window.window ? parent.Window.window.width : implicitWidth) - 24)
    background: StyledRectangle {
        color: Appearance.colors.colTooltip
        radius: Appearance.rounding.verysmall
    }
    contentItem: StyledText {
        text: root.text
        textFormat: Text.PlainText
        font: root.font
        color: Appearance.colors.colOnTooltip
        wrapMode: Text.Wrap
    }
}
