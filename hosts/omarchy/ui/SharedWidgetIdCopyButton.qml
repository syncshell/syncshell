import QtQuick
import Quickshell
import qs.Commons
import "UiConstants.js" as UiConstants

// Copies an ID: the same glyph and "ID" everywhere, only fontSize differs.
SharedWidgetTooltipButton {
    id: root

    property string value: ""
    property string notice: "ID copied"
    property var controller

    function activate() {
        if (!enabled || !value)
            return false;
        copy();
        return true;
    }

    function copy() {
        if (!value)
            return;
        Quickshell.execDetached(["wl-copy", "--", value]);
        if (controller)
            controller.showNotice(notice, UiConstants.BRIEF_NOTICE_VISIBLE_MS);
    }

    text: "ID"
    iconText: "󰆏"
    helpText: "Copy ID"
    bordered: true
    fontSize: Style.font.body
    iconSize: fontSize
    iconGap: 2
    horizontalPadding: Math.round(fontSize / 2)
    verticalPadding: 0
    onClicked: copy()
}
