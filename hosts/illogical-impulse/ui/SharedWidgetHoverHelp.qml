import QtQuick

// The family's tooltip for a part that brings none of its own.
Item {
    id: root
    required property var style
    property string text: ""
    anchors.fill: parent
    // Above its neighbours: a native control keeps the hover to itself.
    z: 1
    HoverHandler {
        id: hover
    }
    Loader {
        anchors.fill: parent
        active: root.text !== "" && hover.hovered
        sourceComponent: root.style.toolTip
        onLoaded: {
            item.text = Qt.binding(() => root.text);
            item.visible = true;
        }
    }
}
