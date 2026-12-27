import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import QtQuick.Dialogs
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.services
import "ui"
import "models/PanelModel.js" as Model
import "../../shared/Paths.js" as Paths

Scope {
    id: root
    required property var host
    readonly property var controller: host.controller
    readonly property var style: host.style
    // Transparent room around each card, for its shadow.
    readonly property int cardInset: 6
    readonly property bool sideVisible: controller.confirmationVisible || controller.formVisible || host.settings.opened
    // The window that opens last gets the keyboard. With a form or question kept
    // from before both would open at once, so the side waits for the panel.
    property bool mainShown: false
    Connections {
        target: mainPane.Window.window
        function onFrameSwapped() {
            root.mainShown = true;
        }
    }
    readonly property var bounds: Model.geometry(host.invokingScreen.width, host.invokingScreen.height, host.anchorRect, {
        width: style.panelWidth,
        height: mainPane.implicitHeight + style.margin * 2 + 12
    }, {
        width: style.formWidth,
        height: sidePane.implicitHeight + style.margin * 2 + 12,
        visible: sideVisible,
        offset: controller.formOffset
    }, host.edge, style.barGap - root.cardInset, 12, root.cardInset * 2)

    // Beside a started program the panel lets go of the keyboard, until it
    // needs it. Only the grab: switching the window's own focus ends that too.
    readonly property bool stepAside: controller.appStarted && !sideVisible && !controller.drift
    onStepAsideChanged: stepAside ? releaseFocus() : registerFocus()
    function registerFocus() {
        if (host.family !== "ii" || stepAside)
            return;
        GlobalFocusGrab.addDismissable(main);
        if (sideVisible)
            GlobalFocusGrab.addDismissable(side);
        else
            GlobalFocusGrab.removeDismissable(side);
    }
    function releaseFocus() {
        GlobalFocusGrab.removeDismissable(main);
        GlobalFocusGrab.removeDismissable(side);
    }
    onSideVisibleChanged: registerFocus()
    Component.onCompleted: {
        registerFocus();
        Qt.callLater(() => {
            if (!root.sideVisible)
                mainPane.forceActiveFocus();
        });
    }
    Component.onDestruction: releaseFocus()

    PanelWindow {
        id: main
        screen: root.host.invokingScreen
        anchors {
            top: true
            left: true
        }
        WlrLayershell.margins.left: root.bounds.main.x
        WlrLayershell.margins.top: root.bounds.main.y
        implicitWidth: root.bounds.main.width
        implicitHeight: root.bounds.main.height
        // The geometry already leaves the bar out.
        exclusionMode: ExclusionMode.Ignore
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.namespace: "quickshell:syncshell"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        Loader {
            id: mainSurface
            anchors.fill: parent
            anchors.margins: root.cardInset
            sourceComponent: root.style.surfaceComponent
            Binding {
                target: mainSurface.item
                property: "footerHeight"
                value: mainPane.footerHeight + root.style.margin + root.style.spacing / 2
            }
        }
        SyncshellPanelPopup {
            id: mainPane
            host: root.host
            anchors.fill: parent
            anchors.margins: root.style.margin + root.cardInset
        }
    }

    PanelWindow {
        id: side
        visible: root.sideVisible && root.mainShown
        screen: root.host.invokingScreen
        anchors {
            top: true
            left: true
        }
        WlrLayershell.margins.left: root.bounds.side.x
        WlrLayershell.margins.top: root.bounds.side.y
        implicitWidth: root.bounds.side.width
        implicitHeight: root.bounds.side.height
        // The geometry already leaves the bar out.
        exclusionMode: ExclusionMode.Ignore
        exclusiveZone: 0
        color: "transparent"
        WlrLayershell.namespace: "quickshell:syncshell-form"
        // Forms and questions hold the keyboard as Omarchy's dialogs do. On
        // demand, Hyprland gives it back to the panel at the next move of the
        // pointer, and what is typed is lost. It stays exclusive throughout:
        // a switch, or a panel that takes no keyboard, can end ii's focus grab,
        // which closes the panel, and again at every opening while a form is
        // kept. Clicks still reach the panel.
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        Loader {
            anchors.fill: parent
            anchors.margins: root.cardInset
            sourceComponent: root.style.surfaceComponent
        }
        SyncshellPanelPopup {
            id: sidePane
            host: root.host
            side: true
            anchors.fill: parent
            anchors.margins: root.style.margin + root.cardInset
        }
    }

    HyprlandFocusGrab {
        active: root.host.family === "waffle" && !root.stepAside
        windows: root.sideVisible ? [main, side] : [main]
        onCleared: root.host.close()
    }
    Connections {
        target: GlobalFocusGrab
        function onDismissed() {
            if (root.host.family === "ii")
                root.host.close();
        }
    }
    Connections {
        target: root.host.settings
        function onOpenedChanged() {
            if (!root.host.settings.opened)
                root.controller.restoreTrigger();
        }
    }
}
