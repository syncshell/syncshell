import QtQuick
import QtQuick.Layouts

// One card detail row at caption size; too long a text elides, whole on hover.
SharedWidgetCaption {
    id: root
    property bool fill: true
    property string tooltip: ""
    Layout.fillWidth: fill
    // An eliding text without a width of its own asks for none and stays empty.
    elide: fill ? Text.ElideRight : Text.ElideNone
    HoverHandler {
        id: hover
    }
    Loader {
        active: root.tooltip !== "" && hover.hovered
        sourceComponent: root.style.toolTip
        onLoaded: {
            item.text = root.tooltip;
            item.visible = true;
        }
    }
}
