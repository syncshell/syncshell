import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Common
import qs.DCommon.Widgets
import "../models/PanelModel.js" as Model
import "UiConstants.js" as UiConstants

// SharedWidgetMultiSelect wraps the `multiple` mode under Omarchy's name.
Item {
    id: root
    property var options: []
    property string value: ""
    property string placeholder: "Choose"
    property string localSearchText: ""
    property var searchOwner: null
    property string searchKey: ""
    readonly property string searchText: searchOwner ? searchOwner[searchKey] : localSearchText
    property int totalCount: options.length
    property bool multiple: false
    property var selectedValues: []
    property var parentPopout: null
    property Component accessory: null
    // Lies over the rows below the accessory, for example the filters.
    property Component details: null
    property bool detailsOpen: false
    property bool opened: false
    property var pointer: null
    readonly property var tracker: parentPopout ? parentPopout.transientSurfaceTracker : null
    readonly property var filteredOptions: options.filter(function (option) {
        return Model.matchesOption(option, root.searchText);
    })
    // An option's `info` puts an info sign beside it and explains it on hover,
    // as Omarchy does for a folder that is already here.
    readonly property string info: multiple ? "" : (options.find(option => option.value === value) || {}).info || ""
    readonly property string displayText: {
        if (multiple) {
            // Up to three names, as in Omarchy.
            if (selectedValues.length > 3)
                return selectedValues.length + " selected";
            return selectedValues.map(value => (options.find(option => option.value === value) || {
                    label: value
                }).label).join(", ") || placeholder;
        }
        for (var index = 0; index < options.length; index++) {
            if (options[index].value === value)
                return options[index].label;
        }
        return placeholder;
    }
    implicitHeight: UiConstants.CONTROL_HEIGHT
    implicitWidth: 220
    signal selected(string value)
    signal toggled(string value)

    function close() {
        if (!opened)
            return;
        opened = false;
        detailsOpen = false;
        trigger.forceActiveFocus();
    }

    function closeDetails() {
        detailsOpen = false;
        list.forceActiveFocus();
    }

    function setSearch(text) {
        if (searchOwner)
            searchOwner[searchKey] = text;
        else
            localSearchText = text;
    }

    // Omarchy's keys: the list has them first, "/" goes to the search and
    // Escape empties that before it closes the list.
    function handleKey(event, editing) {
        var last = filteredOptions.length - 1;
        // The next field would be the search, which closes the open details.
        if (!editing && event.key === Qt.Key_Tab && detailsLoader.item)
            detailsLoader.item.nextItemInFocusChain().forceActiveFocus(Qt.TabFocusReason);
        else if (event.key === Qt.Key_Escape || !editing && event.text === "q") {
            if (detailsOpen)
                closeDetails();
            else if (editing || searchText !== "") {
                setSearch("");
                list.forceActiveFocus();
            } else
                close();
        } else if (!editing && event.text === "/")
            search.forceActiveFocus();
        else if (event.key === Qt.Key_Down || !editing && event.text === "j")
            list.currentIndex = Math.min(last, list.currentIndex + 1);
        else if (event.key === Qt.Key_Up || !editing && event.text === "k")
            list.currentIndex = Math.max(0, list.currentIndex - 1);
        else if ([Qt.Key_Return, Qt.Key_Enter].indexOf(event.key) >= 0 || !editing && event.key === Qt.Key_Space) {
            if (!event.isAutoRepeat)
                choose(Math.max(0, Math.min(list.currentIndex, last)));
        } else
            return;
        event.accepted = true;
    }

    // The list can open right under a resting pointer; only a moving one
    // selects. Seen from the list, scrolling it by keyboard is no movement.
    function pointed(spot, index) {
        var moved = pointer !== null && (Math.abs(spot.x - pointer.x) > 1 || Math.abs(spot.y - pointer.y) > 1);
        if (moved || pointer === null)
            pointer = spot;
        if (moved)
            list.currentIndex = index;
    }

    function choose(index) {
        var row = filteredOptions[index];
        if (!row)
            return;
        if (multiple)
            toggled(row.value);
        else {
            selected(row.value);
            close();
        }
    }

    function focusTrigger() {
        trigger.forceActiveFocus(Qt.TabFocusReason);
    }

    function open() {
        if (opened) {
            close();
            return;
        }
        var host = root.QsWindow.window;
        if (!host)
            return;
        menu.anchor.window = host;
        menu.anchor.rect.x = 0;
        menu.anchor.rect.y = 0;
        menu.anchor.edges = Edges.Top | Edges.Left;
        menu.anchor.gravity = Edges.Bottom | Edges.Right;
        menu.anchor.adjustment = PopupAdjustment.None;
        var point = root.QsWindow.itemPosition(trigger);
        // A short host, such as a content-sized side form, would force the
        // list over the form; the popup may extend past it to open below.
        var listHeight = Math.min(content.implicitHeight + UiConstants.LIST_PADDING * 2, 420) + UiConstants.LIST_GAP;
        menu.implicitWidth = Math.max(host.width, point.x + root.width + Theme.spacingL);
        // Never past the screen: without room below, the list opens above. The
        // side form knows where it lies; the popout's window can be the screen.
        var room = host.usableHeight || (host.screen && host.height >= host.screen.height * 0.9 ? host.height : Infinity);
        menu.implicitHeight = Math.min(room, Math.max(host.height, point.y + root.height + Math.max(listHeight, details ? UiConstants.VIEW_OPTIONS_ROOM : 0) + Theme.spacingXL));
        menu.originX = point.x;
        menu.originY = point.y;
        menu.anchor.updateAnchor();
        setSearch("");
        pointer = null;
        opened = true;
        Qt.callLater(function () {
            list.currentIndex = Math.max(0, filteredOptions.findIndex(option => option.value === value));
            list.positionViewAtIndex(list.currentIndex, ListView.Contain);
            list.forceActiveFocus();
        });
    }

    onOpenedChanged: if (tracker)
        tracker.setActive(root, opened, opened ? menu : null)
    Component.onDestruction: if (tracker)
        tracker.unregister(root)
    Connections {
        target: root.tracker
        function onCloseRequested() {
            root.close();
        }
    }

    // Tonal field at Omarchy's control height; a filled DButton made the
    // selected label hard to read.
    FocusScope {
        id: trigger
        width: parent.width
        height: root.implicitHeight
        activeFocusOnTab: root.enabled
        Keys.onPressed: event => {
            if ([Qt.Key_Space, Qt.Key_Return, Qt.Key_Enter, Qt.Key_Down].indexOf(event.key) < 0)
                return;
            event.accepted = true;
            if (!event.isAutoRepeat && root.enabled)
                root.open();
        }
        StyledRect {
            anchors.fill: parent
            radius: Theme.cornerRadiusXS
            color: Theme.chipSurface
            border.width: root.opened ? Theme.outlineWidthFocused : 0
            border.color: Theme.primary
            opacity: root.enabled ? 1 : 0.5
            FocusRing {
                visible: trigger.activeFocus
            }
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.spacingM
                anchors.rightMargin: Theme.spacingS
                SharedWidgetCaption {
                    text: root.displayText
                    color: Theme.onSurface
                    font.pixelSize: Theme.fontSizeMedium
                    wrapMode: Text.NoWrap
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                DIcon {
                    visible: root.info !== ""
                    name: "info"
                    filled: true
                    size: 14
                    color: Theme.warning
                }
                DIcon {
                    name: root.opened ? "expand_less" : "expand_more"
                    size: 16
                    color: Theme.onSurfaceVariant
                }
            }
            StateLayer {
                id: triggerMouse
                anchors.fill: parent
                disabled: !root.enabled
                onClicked: root.open()
            }
            DTooltipHost {
                text: root.info !== "" && !root.opened ? root.info : null
                multiline: true
                target: trigger
                hoverArea: triggerMouse
                side: "top"
            }
        }
    }

    PopupWindow {
        id: menu
        property real originX: 0
        property real originY: 0
        visible: root.opened
        color: "transparent"
        // A click beside takes away what lies on top: first the details, then
        // the list.
        MouseArea {
            anchors.fill: parent
            onClicked: root.detailsOpen ? root.closeDetails() : root.close()
        }
        // The surface of Dux's own menus, with a line that stands out from the
        // panel below: both have the same color.
        ElevationShadow {
            anchors.fill: surface
            level: Theme.elevationLevel2
            targetRadius: surface.radius
            targetColor: Theme.floatingSurface
            borderColor: Theme.outline
            borderWidth: Theme.outlineWidth
            shadowEnabled: Theme.elevationEnabled
        }
        Item {
            id: surface
            readonly property real radius: Theme.cornerRadiusS
            readonly property bool below: menu.originY + root.height + UiConstants.LIST_GAP + height <= menu.height
            width: root.width
            height: Math.min(menu.height, content.implicitHeight + UiConstants.LIST_PADDING * 2)
            x: Math.max(0, Math.min(menu.width - width, menu.originX))
            y: Math.max(0, below ? menu.originY + root.height + UiConstants.LIST_GAP : menu.originY - height - UiConstants.LIST_GAP)
            MouseArea {
                anchors.fill: parent
            }
            ColumnLayout {
                id: content
                anchors.fill: parent
                anchors.margins: UiConstants.LIST_PADDING
                spacing: UiConstants.LIST_PADDING
                RowLayout {
                    id: searchRow
                    Layout.fillWidth: true
                    spacing: UiConstants.ACTION_GAP
                    DTextField {
                        id: search
                        Layout.fillWidth: true
                        Layout.preferredHeight: UiConstants.CONTROL_HEIGHT
                        controlHeight: UiConstants.CONTROL_HEIGHT
                        topPadding: 0
                        bottomPadding: 0
                        font.pixelSize: Theme.fontSizeMedium
                        placeholderText: "To search press '/'"
                        text: root.searchText
                        onTextEdited: {
                            root.setSearch(text);
                            list.currentIndex = 0;
                        }
                        // Return comes through here; accepted fires for the same
                        // press and would choose a second time.
                        Keys.priority: Keys.BeforeItem
                        Keys.onPressed: event => root.handleKey(event, true)
                        onFocusStateChanged: hasFocus => {
                            if (hasFocus)
                                root.detailsOpen = false;
                        }
                    }
                    // Only while something is hidden, as in Omarchy.
                    SharedWidgetCaption {
                        visible: root.filteredOptions.length < root.totalCount
                        text: "(" + root.filteredOptions.length + " of " + root.totalCount + ")"
                    }
                    Loader {
                        sourceComponent: root.accessory
                        visible: sourceComponent !== null
                    }
                }
                SharedWidgetCaption {
                    Layout.fillWidth: true
                    Layout.margins: Theme.spacingXS
                    visible: root.filteredOptions.length === 0
                    horizontalAlignment: Text.AlignHCenter
                    text: "No matches"
                }
                DListView {
                    id: list
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredHeight: Math.min(UiConstants.CONTROL_HEIGHT * 8, contentHeight)
                    clip: true
                    model: root.filteredOptions
                    currentIndex: -1
                    Keys.priority: Keys.BeforeItem
                    Keys.onPressed: event => root.handleKey(event, false)
                    delegate: StyledRect {
                        id: option
                        required property var modelData
                        required property int index
                        width: list.width
                        height: UiConstants.CONTROL_HEIGHT
                        color: ListView.isCurrentItem ? Theme.chipSurface : "transparent"
                        radius: Theme.cornerRadiusXS
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.spacingS
                            anchors.rightMargin: Theme.spacingS
                            spacing: Theme.spacingS
                            DIcon {
                                visible: root.multiple
                                name: root.selectedValues.indexOf(option.modelData.value) >= 0 ? "check_box" : "check_box_outline_blank"
                                size: 18
                                color: Theme.onSurface
                            }
                            StyledText {
                                text: option.modelData.label
                                textFormat: Text.PlainText
                                Layout.fillWidth: true
                                wrapMode: Text.NoWrap
                                elide: Text.ElideRight
                            }
                            DIcon {
                                visible: !!option.modelData.info
                                name: "info"
                                filled: true
                                size: 14
                                color: Theme.warning
                            }
                            SharedWidgetCaption {
                                visible: text !== ""
                                text: option.modelData.trailing || ""
                                Layout.maximumWidth: option.width * 0.45
                                wrapMode: Text.NoWrap
                                elide: Text.ElideRight
                            }
                            // Room for the dot, which lies above the row's mouse area.
                            Item {
                                visible: statusDot.visible
                                implicitWidth: UiConstants.STATUS_DOT
                            }
                        }
                        MouseArea {
                            id: optionMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPositionChanged: mouse => root.pointed(mapToItem(list, mouse.x, mouse.y), option.index)
                            onClicked: root.choose(option.index)
                        }
                        DTooltipHost {
                            text: option.modelData.info || null
                            multiline: true
                            target: option
                            hoverArea: optionMouse
                            side: "top"
                        }
                        // The dot alone is too small to hit.
                        Item {
                            id: statusDot
                            visible: !!option.modelData.statusRole
                            width: UiConstants.STATUS_TARGET
                            height: UiConstants.STATUS_TARGET
                            anchors.right: parent.right
                            anchors.rightMargin: Theme.spacingS - (UiConstants.STATUS_TARGET - UiConstants.STATUS_DOT) / 2
                            anchors.verticalCenter: parent.verticalCenter
                            Rectangle {
                                anchors.centerIn: parent
                                width: UiConstants.STATUS_DOT
                                height: UiConstants.STATUS_DOT
                                radius: width / 2
                                color: Theme[option.modelData.statusRole || "onSurfaceVariant"]
                            }
                            HoverHandler {
                                onHoveredChanged: hovered ? statusTip.schedule() : statusTip.dismiss()
                            }
                            DTooltipHost {
                                id: statusTip
                                text: option.modelData.help || null
                                target: statusDot
                                side: "top"
                            }
                        }
                    }
                }
            }
            // Over the rows, so that such a click chooses no entry.
            MouseArea {
                anchors.fill: parent
                anchors.topMargin: searchRow.height + UiConstants.LIST_PADDING
                visible: root.detailsOpen
                onClicked: root.closeDetails()
            }
            ElevationShadow {
                anchors.fill: detailsCard
                visible: detailsCard.visible
                level: Theme.elevationLevel2
                targetRadius: surface.radius
                targetColor: Theme.floatingSurface
                borderColor: Theme.outline
                borderWidth: Theme.outlineWidth
                shadowEnabled: Theme.elevationEnabled
            }
            Item {
                id: detailsCard
                visible: root.detailsOpen
                anchors.right: parent.right
                anchors.rightMargin: UiConstants.LIST_PADDING
                y: Math.min(searchRow.height + UiConstants.LIST_PADDING * 2, menu.height - surface.y - height)
                width: Math.min(parent.width - UiConstants.LIST_PADDING * 2, detailsLoader.implicitWidth + Theme.spacingS * 2)
                height: detailsLoader.implicitHeight + Theme.spacingS * 2
                MouseArea {
                    anchors.fill: parent
                }
                Loader {
                    id: detailsLoader
                    anchors.fill: parent
                    anchors.margins: Theme.spacingS
                    active: root.detailsOpen
                    sourceComponent: root.details
                    Keys.onEscapePressed: event => root.handleKey(event, false)
                }
            }
        }
    }
}
