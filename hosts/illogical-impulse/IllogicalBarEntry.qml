import QtQuick
import Quickshell
import qs.modules.common
import qs.modules.common.widgets
import qs.syncshell as Syncshell
import "ui"
import "models/PanelModel.js" as Model

Item {
    id: root
    readonly property var host: Syncshell.Registry.owner
    readonly property string tip: host ? Model.barTooltip(host.service) : ""
    // On ii's bar at the left or right, the side its tooltip stands on.
    readonly property int tipEdge: !host || host.family !== "ii" || !Config.options.bar.vertical ? Edges.None
        : Config.options.bar.bottom ? Edges.Left : Edges.Right
    implicitWidth: 32
    implicitHeight: 32
    visible: host !== null && host.enabled
    Loader {
        id: button
        anchors.fill: parent
        active: root.host !== null && root.host.style !== null
        sourceComponent: SharedWidgetTextButton {
            style: root.host.style
            text: ""
            accessibleLabel: "Syncshell"
            help: root.tipEdge === Edges.None ? root.tip : ""
            Accessible.description: root.tip
            selected: root.host.opened
            onClicked: root.host.toggle(root)
            onAlternate: root.host.toggle(root)
            SharedWidgetMonoIcon {
                style: root.host.style
                monochrome: root.host.settings.values.monochrome
                anchors.centerIn: parent
                width: 20
                height: 20
                source: Qt.resolvedUrl("../../assets/" + (root.host.settings.values.monochrome ? "mono/" : "") + "status-" + Model.iconVariant(root.host.service) + ".svg")
            }
        }
    }
    // The bar's window is too narrow there for a tooltip inside it: a window of
    // its own beside the bar, as far off as ii's StyledPopup.
    Loader {
        anchors.fill: parent
        active: root.tipEdge !== Edges.None
        sourceComponent: PopupToolTip {
            text: root.tip
            anchorEdges: root.tipEdge
            horizontalMargin: (Appearance.sizes.verticalBarWidth - root.width) / 2 + Appearance.sizes.elevationMargin
            extraVisibleCondition: !!button.item && !!button.item.item && button.item.item.hovered
        }
    }
}
