import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts
import "../models/PanelModel.js" as Model
import "../models/PanelNavigation.js" as Navigation

Item {
    id: root
    required property var style
    required property var controller
    property string selectorKey: "folder"
    property string label: "Choose"
    property string help: ""
    property string detail: ""
    // An info sign before the detail, explained on hover, as Omarchy does for
    // a folder that is already here. Options carry their own `info`.
    property string info: ""
    property var options: []
    property string selectedId: ""
    property bool multiple: false
    property var selectedIds: []
    property Component headerAccessory: null
    property Component optionsContent: null
    property bool showSummary: true
    // Omarchy's long lists open with a search row.
    property bool searchable: multiple
    // Counted against every row, also those a filter hides.
    property int totalCount: options.length
    signal chosen(string id)
    signal changed(var ids)
    readonly property bool expanded: controller.selector === selectorKey
        || controller.selectorStack.indexOf(selectorKey) >= 0
    readonly property var filtered: options.filter(row => Model.matches(row, controller.queries[selectorKey] || ""))
    readonly property alias triggerItem: trigger
    // A press on the trigger closes the open list as a press outside it; the
    // same click must not open it again on release.
    property double closedAt: 0
    property bool searchNext: false
    readonly property alias popupItem: popup
    readonly property bool navigationControl: true
    implicitWidth: trigger.implicitWidth
    implicitHeight: style.controlHeight
    objectName: selectorKey

    function focusControl() { trigger.focusControl(); }
    function select(id) {
        var option = Model.byId(options, id);
        if (!option || option.enabled === false) return;
        if (multiple) changed(Model.toggle(selectedIds, id));
        else { chosen(id); controller.closeSelector(); }
    }
    function enabledIndex(start, direction) {
        for (let index = start; index >= 0 && index < filtered.length; index += direction)
            if (filtered[index].enabled !== false) return index;
        return -1;
    }
    function initialIndex() {
        var selected = multiple ? selectedIds[0] : selectedId;
        var index = filtered.findIndex(row => row.id === selected && row.enabled !== false);
        return index >= 0 ? index : enabledIndex(0, 1);
    }
    function setQuery(value) {
        controller.queries = Object.assign({}, controller.queries, {[selectorKey]: value});
        if (controller.selector === selectorKey) controller.query = value;
    }
    function focusList() {
        if (!list.item) return;
        if (list.item.currentIndex < 0) list.item.currentIndex = enabledIndex(0, 1);
        list.item.forceActiveFocus();
    }
    function handleKey(event) {
        if (controller.selector !== selectorKey) return;
        if (controller.viewOptionsOpen) {
            if (event.key === Qt.Key_Escape || event.key === Qt.Key_Q) { controller.viewOptionsOpen = false; event.accepted = true; }
            else {
                let focused = root.Window.window ? root.Window.window.activeFocusItem : null;
                if (focused && typeof focused.cursorPosition !== "undefined") return;
                let dx = event.key === Qt.Key_Left || event.key === Qt.Key_H ? -1
                    : event.key === Qt.Key_Right || event.key === Qt.Key_L ? 1 : 0;
                let dy = event.key === Qt.Key_Up || event.key === Qt.Key_K ? -1
                    : event.key === Qt.Key_Down || event.key === Qt.Key_J ? 1 : 0;
                if ([Qt.Key_Return, Qt.Key_Enter].indexOf(event.key) >= 0 && viewOptions.item) {
                    let choice = Navigation.controls(viewOptions.item).find(control => Navigation.contains(control, focused));
                    if (choice && !event.isAutoRepeat) choice.clicked(choice);
                    event.accepted = true;
                } else if ((dx || dy) && viewOptions.item) {
                    let next = Navigation.move(viewOptions.item, focused, dx, dy);
                    if (next) next.focusControl();
                    event.accepted = true;
                }
            }
            return;
        }
        var editing = search.item && search.item.activeFocus;
        if (!editing && searchable && event.key === Qt.Key_Slash) search.focusControl();
        else if (!editing && optionsContent && (event.key === Qt.Key_Right || event.key === Qt.Key_L)) controller.viewOptionsOpen = true;
        else if (event.key === Qt.Key_Escape || !editing && event.key === Qt.Key_Q) {
            // Escape leaves the search first, then the list, as in Omarchy.
            if (editing || controller.queries[selectorKey]) { setQuery(""); focusList(); }
            else controller.closeSelector();
        }
        else if (event.key === Qt.Key_Down || !editing && event.key === Qt.Key_J) {
            if (list.item) {
                if (!editing) {
                    let next = enabledIndex(list.item.currentIndex + 1, 1);
                    if (next >= 0) list.item.currentIndex = next;
                }
                focusList();
            }
        } else if (event.key === Qt.Key_Up || !editing && event.key === Qt.Key_K) {
            let previous = list.item ? enabledIndex(list.item.currentIndex - 1, -1) : -1;
            if (previous >= 0) list.item.currentIndex = previous;
            else search.focusControl();
        } else if (!editing && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)) {
            if (!event.isAutoRepeat && list.item && filtered[list.item.currentIndex]) select(filtered[list.item.currentIndex].id);
        } else return;
        event.accepted = true;
    }
    function placePopup() {
        if (!popup.parent) return;
        var point = trigger.mapToItem(popup.parent, 0, 0);
        var room = popup.parent, gap = popup.padding;
        var width = Math.max(1, Math.min(style.menuWidth, room.width - 16));
        var x = Math.max(8, Math.min(point.x, room.width - width - 8));
        var height = Math.min(content.implicitHeight + gap * 2, Math.max(1, room.height - 16));
        var y = Math.max(8, Math.min(point.y + trigger.height + 4, room.height - height - 8));
        if (point.y + trigger.height + height > room.height - 8
                && point.y - height - 4 >= 8) y = point.y - height - 4;
        var below = searchRow.height + content.spacing;
        filters.y = Math.min(below, room.height - 8 - y - gap - filters.height);
        // Without room below its button it stands beside it: a second click
        // there closes it, so it must not lie on top.
        filters.anchors.rightMargin = filters.y < below ? accessory.width + searchRow.spacing : 0;
        // While the filters are open a press anywhere else closes only them.
        // Presses reach only the popup's own area, so it covers the whole panel
        // then, unseen: the insets keep the list where it is.
        var covers = filters.visible;
        popup.leftInset = covers ? x : 0;
        popup.topInset = covers ? y : 0;
        popup.rightInset = covers ? room.width - x - width : 0;
        popup.bottomInset = covers ? room.height - y - height : 0;
        popup.x = x - popup.leftInset;
        popup.y = y - popup.topInset;
        popup.width = width + popup.leftInset + popup.rightInset;
        popup.height = height + popup.topInset + popup.bottomInset;
    }
    onFilteredChanged: if (list.item) {
        list.item.currentIndex = initialIndex();
        selectionPosition.restart();
    }
    onExpandedChanged: {
        if (expanded) popup.open();
        else popup.close();
    }
    Component.onCompleted: if (expanded) popup.open()
    SharedWidgetTextButton {
        id: trigger
        objectName: root.selectorKey + "-trigger"
        anchors.fill: parent
        style: root.style
        help: root.help || (root.expanded ? "" : root.info)
        info: root.info !== ""
        selected: root.expanded
        field: true
        detail: root.detail
        text: root.multiple && root.showSummary ? root.label + " · " + root.selectedIds.filter(id => root.options.some(row => row.id === id)).length + " selected" : root.label
        onClicked: if (Date.now() - root.closedAt > 250) root.controller.openSelector(root.selectorKey)
    }
    Popup {
        id: popup
        objectName: root.selectorKey + "-popup"
        parent: Overlay.overlay
        popupType: Popup.Item
        modal: false
        dim: false
        focus: true
        padding: root.style.spacing
        leftPadding: padding + leftInset
        topPadding: padding + topInset
        rightPadding: padding + rightInset
        bottomPadding: padding + bottomInset
        closePolicy: Popup.CloseOnPressOutside
        background: Loader { sourceComponent: root.style.menuSurface }
        onOpened: {
            root.placePopup();
            if (list.item) {
                list.item.currentIndex = root.initialIndex();
                list.item.positionViewAtIndex(list.item.currentIndex, ListView.Contain);
            }
            // The list has the keys first; "/" searches, as in Omarchy.
            root.focusList();
            selectionPosition.restart();
        }
        onClosed: {
            root.closedAt = Date.now();
            root.setQuery("");
            if (root.controller.presentationActive && root.controller.selector === root.selectorKey) root.controller.closeSelector();
        }
        contentItem: Item {
            Keys.priority: Keys.AfterItem
            Keys.onPressed: event => root.handleKey(event)
            ColumnLayout {
                id: content
                anchors.fill: parent
                spacing: root.style.spacing
                RowLayout {
                    id: searchRow
                    Layout.fillWidth: true
                    visible: root.searchable
                    SharedWidgetNativeField {
                        id: search
                        objectName: root.selectorKey + "-search"
                        style: root.style
                        Layout.fillWidth: true
                        Layout.preferredHeight: root.style.controlHeight
                        kind: root.style.searchField
                        placeholder: item && item.activeFocus ? "" : "To search press '/'"
                        accessibleLabel: "Search"
                        text: root.controller.queries[root.selectorKey] || ""
                        onEdited: value => root.setQuery(value)
                        Keys.onDownPressed: root.focusList()
                        onAccepted: {
                            if (root.filtered.length === 1) root.select(root.filtered[0].id);
                            else root.focusList();
                        }
                    }
                    // Only while something is hidden, as in Omarchy.
                    SharedWidgetCaption {
                        style: root.style
                        visible: root.filtered.length < root.totalCount
                        text: "(" + root.filtered.length + " of " + root.totalCount + ")"
                    }
                    Loader { id: accessory; sourceComponent: root.headerAccessory }
                }
                Loader {
                    id: list
                    objectName: root.selectorKey + "-list"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: Math.min(root.style.controlHeight, Layout.preferredHeight)
                    Layout.preferredHeight: item ? Math.min(root.style.controlHeight * 6, item.contentHeight) : 0
                    sourceComponent: root.style.list
                    Binding { target: list.item; property: "model"; value: root.filtered }
                    Binding { target: list.item; property: "delegate"; value: rowDelegate }
                    Binding { target: list.item; property: "keyNavigationEnabled"; value: false }
                    Binding { target: list.item; property: "activeFocusOnTab"; value: true }
                    Keys.onPressed: event => root.handleKey(event)
                }
                SharedWidgetNativeText {
                    objectName: root.selectorKey + "-empty"
                    style: root.style
                    visible: root.filtered.length === 0
                    text: "No matches"
                    muted: true
                    Layout.fillWidth: true
                }
                }
            MouseArea {
                anchors.fill: parent
                anchors.leftMargin: -popup.leftPadding
                anchors.topMargin: -popup.topPadding
                anchors.rightMargin: -popup.rightPadding
                anchors.bottomMargin: -popup.bottomPadding
                visible: filters.visible
                hoverEnabled: true
                onClicked: event => {
                    root.searchNext = search.contains(mapToItem(search, event.x, event.y));
                    root.controller.viewOptionsOpen = false;
                }
                onWheel: event => event.accepted = true
            }
            // Omarchy's small window over the list, below its button.
            Item {
                id: filters
                objectName: root.selectorKey + "-filters"
                visible: root.optionsContent !== null && root.controller.viewOptionsOpen
                anchors.right: parent.right
                width: Math.min(parent.width, viewOptions.implicitWidth + 16)
                height: viewOptions.implicitHeight + 16
                MouseArea { anchors.fill: parent; hoverEnabled: true }
                Loader { anchors.fill: parent; sourceComponent: root.style.menuSurface }
                Loader {
                    id: viewOptions
                    x: 8
                    y: 8
                    width: parent.width - 16
                    active: filters.visible
                    sourceComponent: root.optionsContent
                }
            }
        }
    }
    Timer {
        id: optionFocus
        interval: 32
        onTriggered: if (root.expanded && root.controller.viewOptionsOpen && viewOptions.item) {
            var controls = Navigation.controls(viewOptions.item);
            if (controls.length) controls[0].focusControl();
        }
    }
    Timer {
        id: selectionPosition
        interval: 32
        onTriggered: if (root.expanded && list.item && list.item.currentIndex >= 0)
            list.item.positionViewAtIndex(list.item.currentIndex, ListView.Contain)
    }
    Timer { interval: 16; running: popup.visible; repeat: true; onTriggered: root.placePopup() }
    Component {
        id: rowDelegate
        Loader {
            id: row
            required property var modelData
            required property int index
            width: list.width
            height: item ? item.implicitHeight : root.style.controlHeight
            sourceComponent: root.style.choice
            Binding { target: row.item; property: "enabled"; value: row.modelData.enabled !== false }
            Binding { target: row.item; property: "label"; value: row.modelData.label }
            Binding { target: row.item; property: "multiple"; value: root.multiple }
            Binding { target: row.item; property: "statusText"; value: row.modelData.trailing || "" }
            Binding { target: row.item; property: "dot"; value: !!row.modelData.status }
            Binding { target: row.item; property: "statusColor"; value: root.style.colorFor(row.modelData.role || "foreground") }
            Binding { target: row.item; property: "help"; value: row.modelData.info || row.modelData.help || "" }
            Binding { target: row.item; property: "info"; value: !!row.modelData.info }
            Binding { target: row.item; property: "infoColor"; value: root.style.colorFor("warning") }
            Binding { target: row.item; property: "current"; value: list.item && list.item.currentIndex === row.index && list.item.activeFocus }
            Binding { target: row.item; property: "selected"; value: root.multiple ? root.selectedIds.indexOf(row.modelData.id) >= 0 : root.selectedId === row.modelData.id }
            Connections { target: row.item; function onActivated() { root.select(row.modelData.id); } }
        }
    }
    Connections {
        target: root.controller
        function onViewOptionsOpenChanged() {
            if (!root.optionsContent || !root.expanded) return;
            Qt.callLater(() => {
                if (!root.expanded || !popup.visible) return;
                if (root.controller.viewOptionsOpen && viewOptions.item) {
                    optionFocus.restart();
                } else {
                    // A click into the search closed them: go on there.
                    if (root.searchNext) search.focusControl();
                    else root.focusList();
                    root.searchNext = false;
                }
            });
        }
        function onFocusRequested(key) {
            if (key === root.selectorKey + "-trigger") trigger.focusControl();
            else if (key === "selector-search" && root.controller.selector === root.selectorKey) search.focusControl();
        }
    }
}
