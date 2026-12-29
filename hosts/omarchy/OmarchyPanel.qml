pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Window
import qs.Commons
import qs.Ui
import "controllers" as Controllers
import "ui"
import "ui/UiConstants.js" as UiConstants
import "Bridge.js" as Bridge

Panel {
    id: root

    ipcTarget: moduleName

    readonly property var directService: bar && bar.shell && moduleName ? bar.shell.serviceFor(moduleName) : null
    // Only used when the bar's lookup has nothing; see Bridge.js.
    property var bridgedService: null
    property var stopBridge: null
    readonly property var syncthing: directService || bridgedService

    function configureService() {
        if (!syncthing)
            return;
        syncthing.setRefreshInterval(setting("refreshIntervalSec", 60));
    }

    function showBarTooltip() {
        if (!bar || !button.tooltipHovered || panelController.tooltip === "")
            return;
        bar.showTooltip(button, panelController.tooltip);
    }

    onSyncthingChanged: configureService()
    onSettingsChanged: configureService()
    // Set, not bound: the controller reacts before the popup opens or closes.
    onOpenedChanged: panelController.opened = opened
    Component.onCompleted: {
        stopBridge = Bridge.watch(service => root.bridgedService = service);
        configureService();
        panelController.applySavedFolderView();
    }
    Component.onDestruction: {
        if (stopBridge)
            stopBridge();
    }

    // Named import, as qs.Ui has a PanelController of its own.
    Controllers.PanelController {
        id: panelController
        bar: root.bar
        syncthing: root.syncthing
        onOpenRequested: root.open()
        onCloseRequested: root.close()
    }

    implicitWidth: button.implicitWidth
    implicitHeight: button.implicitHeight

    Timer {
        id: barTooltipTimer
        interval: UiConstants.TOOLTIP_DELAY_MS
        onTriggered: root.showBarTooltip()
    }

    // WidgetButton, not BarIconButton: the host fits the mark's width, which
    // includes the side nodes, so its ring would draw smaller than round glyphs.
    // Sizing the ring to the theme's icon size keeps it optically level.
    WidgetButton {
        id: button
        anchors.fill: parent
        bar: root.bar
        labelVisible: false
        hasVisualContent: true
        fixedWidth: vertical ? -1 : Style.bar.iconSlot
        fixedHeight: vertical ? Style.bar.iconSlot : -1

        Item {
            id: iconBox
            // A raster drawn at fractional device pixels is resampled and blurs,
            // so size and place it on whole pixels. Qt's Screen ratio is
            // integral; the window carries the fractional one.
            readonly property real dpr: Window.window ? Window.window.devicePixelRatio : 1
            // The mono view box is 14.5 units; the ring spans 13.31 of them. The
            // branded disc shares the box so both styles read the same size.
            readonly property real logicalSize: Style.bar.iconSize * 14.5 / 13.31
            property real snapX: 0
            property real snapY: 0

            function align() {
                var p = button.mapToItem(null, (button.width - width) / 2, (button.height - height) / 2);
                snapX = Math.round(p.x * dpr) / dpr - p.x;
                snapY = Math.round(p.y * dpr) / dpr - p.y;
            }

            width: Math.round(logicalSize * dpr) / dpr
            height: width
            x: (button.width - width) / 2 + snapX
            y: (button.height - height) / 2 + snapY
            scale: button.pressScale
            opacity: root.syncthing && root.syncthing.online ? 1.0 : 0.55

            // The bar moves widgets as neighbours resize; re-snap before each frame.
            Connections {
                target: iconBox.Window.window
                function onAfterAnimating() {
                    iconBox.align();
                }
            }

            // Keep the effect warm under the brand icon for reliable live switches.
            SharedWidgetMonoIcon {
                anchors.fill: parent
                source: panelController.themedIconSource
                tint: button.foreground
            }

            Image {
                anchors.fill: parent
                source: panelController.syncthingIconSource
                sourceSize.width: width
                sourceSize.height: height
                fillMode: Image.PreserveAspectFit
                smooth: true
                visible: !panelController.themedIcon
            }
        }
        active: panelController.hasProblems
        tooltipText: ""
        onTooltipHoveredChanged: {
            if (tooltipHovered)
                barTooltipTimer.restart();
            else {
                barTooltipTimer.stop();
                if (root.bar)
                    root.bar.hideTooltip(button);
            }
        }
        onPressed: root.toggle()
    }

    SyncshellPanelPopup {
        id: popup
        anchorItem: button
        controller: panelController
        owner: root
        bar: root.bar
        open: panelController.opened
    }
}
