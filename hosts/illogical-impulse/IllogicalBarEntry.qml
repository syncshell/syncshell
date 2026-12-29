import QtQuick
import Quickshell
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.waffle.looks
import qs.syncshell as Syncshell
import "ui"
import "models/PanelModel.js" as Model

Item {
    id: root
    readonly property var host: Syncshell.Registry.owner
    readonly property string tip: host ? Model.barTooltip(host.service) : ""
    // The side a tooltip outside the bar stands on: waffle's always does, ii's
    // on a bar at the left or right.
    readonly property int tipEdge: !host ? Edges.None
        : host.family === "waffle" ? Config.options.waffles.bar.bottom ? Edges.Top : Edges.Bottom
        : !Config.options.bar.vertical ? Edges.None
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
    // Inside the bar's window it would be squeezed to a vertical bar's width, or
    // lie on the icon and take its clicks: a window of its own beside the bar.
    readonly property bool hovered: !!button.item && !!button.item.item && button.item.item.hovered
    Loader {
        anchors.fill: parent
        active: root.tipEdge !== Edges.None
        sourceComponent: root.host && root.host.family === "waffle" ? waffleTip : narrowTip
    }
    Component {
        id: narrowTip
        PopupToolTip {
            text: root.tip
            anchorEdges: root.tipEdge
            // As far off as ii's StyledPopup.
            horizontalMargin: (Appearance.sizes.verticalBarWidth - root.width) / 2 + Appearance.sizes.elevationMargin
            extraVisibleCondition: root.hovered
        }
    }
    Component {
        id: waffleTip
        WPopupToolTip {
            text: root.tip
            anchorEdges: root.tipEdge
            // Waffle's own buttons are as high as the bar, this icon is not.
            verticalMargin: visualMargin + Math.max(0, (root.QsWindow.window ? root.QsWindow.window.height - root.height : 0) / 2)
            extraVisibleCondition: root.hovered
        }
    }
}
