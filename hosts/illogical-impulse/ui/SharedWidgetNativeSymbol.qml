import QtQuick

// Host-only: ii and Waffle draw their icons differently, chosen at runtime.
Loader {
    id: root
    required property var style
    property string name: ""
    property string tone: "foreground"
    property string size: "body"
    sourceComponent: style.symbol
    Binding {
        target: root.item
        property: "name"
        value: root.name
    }
    Binding {
        target: root.item
        property: "size"
        value: root.style.fontSize(root.size)
    }
    Binding {
        target: root.item
        property: "color"
        value: root.style.colorFor(root.tone)
    }
}
