import qs.modules.common
import QtQuick
import qs.modules.common.widgets

IconToolbarButton {
    id: root
    property color contentColor: Appearance.colors.colOnLayer0
    property bool destructive: false
    property int symbolSize: 0
    property string label: ""
    property bool busy: false
    property string accessibleLabel: label
    property string actionIcon: "refresh"
    property bool selected: false
    property string help: ""
    signal activated
    signal alternate
    readonly property var icons: ({
            refresh: "refresh",
            settings: "settings",
            scan: "sync",
            add: "add",
            close: "close",
            browse: "folder_open",
            share: "share",
            link: "link",
            copy: "content_copy",
            delete: "delete",
            check: "check",
            folders: "folder_copy",
            filter: "tune",
            help: "help"
        })
    text: icons[actionIcon]
    // Measured: the font draws this one glyph a pixel too far left.
    Binding {
        target: root.contentItem
        property: "anchors.horizontalCenterOffset"
        value: root.actionIcon === "share" ? 1 : 0
    }
    Binding {
        target: root.contentItem
        property: "iconSize"
        value: root.symbolSize
        when: root.symbolSize > 0
    }
    // A smaller glyph keeps the room of the usual one for the pointer.
    Binding on implicitHeight {
        when: root.symbolSize > 0
        value: Math.max(root.implicitBackgroundHeight + root.topInset + root.bottomInset, room.implicitHeight + root.topPadding + root.bottomPadding)
    }
    MaterialSymbol {
        id: room
        visible: false
        iconSize: 22
        text: root.text
    }
    colText: contentColor
    toggled: selected
    focusPolicy: Qt.StrongFocus
    Accessible.name: root.accessibleLabel
    Accessible.description: root.help
    onClicked: activated()
    altAction: () => root.alternate()
    Keys.onPressed: event => {
        if (event.isAutoRepeat)
            event.accepted = true;
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            event.accepted = true;
            root.click();
        }
    }
    Keys.onReleased: event => {
        if (event.isAutoRepeat)
            event.accepted = true;
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        color: "transparent"
        border.width: root.activeFocus ? 2 : 0
        border.color: Appearance.colors.colPrimary
        radius: root.buttonRadius
    }
    NativeToolTip {
        text: root.help || root.label
        visible: root.hovered
    }
}
