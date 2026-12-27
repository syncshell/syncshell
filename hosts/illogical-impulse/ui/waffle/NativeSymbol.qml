import QtQuick
import qs.modules.waffle.looks

// Waffle's icon set has no info sign, no folder and only a picture gallery to
// copy, so they are drawn here.
Item {
    id: root
    property string name: ""
    property real size: 16
    property color color: Looks.colors.fg
    implicitWidth: size
    implicitHeight: size
    FluentIcon {
        anchors.centerIn: parent
        visible: root.name !== "info"
        implicitSize: root.size
        icon: !visible ? "" : root.name === "computer" ? "desktop" : root.name === "check" ? "checkmark" : root.name === "refresh" ? "arrow-sync" : root.name
        source: root.name === "folder" || root.name === "copy" ? Qt.resolvedUrl(`${root.name}.svg`) : icon ? `${Looks.iconsPath}/${icon}.svg` : ""
        color: root.color
    }
    Rectangle {
        anchors.fill: parent
        visible: root.name === "info"
        color: "transparent"
        radius: width / 2
        border.width: 1
        border.color: root.color
        WText {
            anchors.centerIn: parent
            text: "i"
            color: root.color
            font.pixelSize: Math.round(root.size * 0.7)
        }
    }
}
