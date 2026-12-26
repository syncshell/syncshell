import QtQuick
import qs.modules.waffle.looks

// Waffle's menus: this pane with its border, on the menu color.
WPane {
    id: root
    implicitWidth: 0
    implicitHeight: 0
    color: Looks.colors.bg1Base
    contentItem: Item {
        implicitWidth: Math.max(0, root.width - 2)
        implicitHeight: Math.max(0, root.height - 2)
    }
}
