pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC
import Caelestia.Config
import qs.components
import qs.services

QQC.ToolTip {
    id: root
    // Popup items carry no screen; resolve tokens through the visual parent.
    readonly property Item tokens: parent
    delay: 500
    // Keep the tip inside the panel window instead of cutting it at the edge.
    margins: tokens.Tokens.padding.small
    horizontalPadding: tokens.Tokens.padding.small
    verticalPadding: tokens.Tokens.padding.extraSmall
    // As wide as its longest line; it wraps only at the panel's own width.
    width: {
        const natural = Math.ceil(label.implicitWidth) + leftPadding + rightPadding;
        return panel ? Math.min(natural, panel.width - margins * 2) : natural;
    }
    // The popout clips to the panel, not the window: keep the tip inside it.
    x: {
        const centred = (parent.width - width) / 2;
        if (!panel)
            return centred;
        const left = parent.mapToItem(panel, 0, 0).x;
        return Math.max(margins - left, Math.min(centred, panel.width - margins - left - width));
    }
    // The inactive tab page is transparent but still hovered, and a modal
    // confirmation does not stop hover beneath it; tips stay hidden then.
    property bool onHiddenPage: false
    property var panel: null
    readonly property bool suppressed: onHiddenPage || !!panel && panel.modalOpen === true
    function transparent(item) {
        for (let node = item; node; node = node.parent) {
            if (node.objectName === "syncshellPanel")
                panel = node;
            if (node.opacity === 0)
                return true;
        }
        return false;
    }
    onAboutToShow: onHiddenPage = transparent(parent)
    contentItem: StyledText {
        id: label
        visible: !root.suppressed
        text: root.text
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        font: root.tokens.Tokens.font.label.medium
    }
    background: StyledRect {
        visible: !root.suppressed
        color: Colours.palette.m3surfaceContainerHigh
        radius: root.tokens.Tokens.rounding.small
        border.width: 1
        border.color: Colours.palette.m3outlineVariant
    }
}
