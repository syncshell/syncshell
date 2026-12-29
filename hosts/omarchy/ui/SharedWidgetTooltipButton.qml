import QtQuick
import qs.Commons
import qs.Ui as Ui

// Not folded into SharedWidgetTextButton: that swaps in an inert copy when disabled.
Ui.Button {
    id: root

    property string helpText: ""
    property real iconGap: Style.spacing.controlGap

    tooltipText: ""

    // Omarchy's button has no property for it.
    Component.onCompleted: {
        for (const child of children)
            if (child.spacing === Style.spacing.controlGap)
                child.spacing = Qt.binding(() => root.iconGap);
    }

    HoverHandler {
        id: tooltipHover
    }

    SharedWidgetToolTip {
        visible: root.helpText !== "" && tooltipHover.hovered
        text: root.helpText
        tooltipBackground: root.tooltipBackground
        tooltipForeground: root.tooltipForeground
        tooltipBorder: root.tooltipBorder
        fontFamily: root.fontFamily
    }
}
