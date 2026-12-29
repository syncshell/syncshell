pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.components.containers
import qs.components.effects
import qs.services
import "."
import "../models/PanelModel.js" as Model

Item {
    id: root
    implicitWidth: trigger.implicitWidth
    implicitHeight: trigger.implicitHeight
    readonly property Item boundary: {
        var item = parent;
        while (item && item.objectName !== "syncshellPanel")
            item = item.parent;
        return item;
    }
    property bool alive: true
    Component.onDestruction: alive = false
    property var options: []
    property string value: ""
    property string placeholder: "Select"
    // What is selected, when a filter hides it from the list.
    property string selectedLabel: ""
    property bool disabled: false
    property bool multiple: false
    property var selectedIds: []
    // Omarchy's long lists open with a search row; the folder list adds its
    // filters beside it.
    property bool searchable: multiple
    property var filterController: null
    property int totalCount: options.length
    property bool filtersOpen: false
    property string help: ""
    // An option's `info` puts an info sign before its trailing text and
    // explains it on hover, as Omarchy does for a folder that is already here.
    readonly property var current: multiple ? null : options.find(o => o.value === value) || null
    readonly property string triggerHelp: help || current?.info || ""
    property string query: ""
    readonly property var filtered: options.filter(o => Model.matchesOption(o, query))
    // An open list does not outlive its field.
    onVisibleChanged: if (!visible)
        menu.close()
    // The form's own first stop, instead of "Cancel" above it.
    property bool initialFocus: false
    function focusTrigger() {
        trigger.forceActiveFocus();
    }
    signal chosen(string value)
    signal toggled(string value)

    // A field-like trigger: caption left, chevron right, as in Omarchy.
    StyledRect {
        id: trigger
        objectName: root.initialFocus && !root.disabled ? "syncshellInitialFocus" : ""
        anchors.fill: parent
        implicitWidth: triggerLabel.implicitWidth + chevron.implicitWidth + Tokens.padding.medium * 3
        // Even, like the shell's icon buttons, so the row has one height.
        implicitHeight: 2 * Math.ceil((Math.max(triggerLabel.implicitHeight, chevron.implicitHeight) + Tokens.padding.small * 2) / 2)
        radius: Tokens.rounding.small
        color: root.disabled ? Colours.tPalette.m3surfaceContainer : Colours.palette.m3surfaceContainerHigh
        border.width: activeFocus ? 2 : 1
        border.color: activeFocus || menu.visible ? Colours.palette.m3primary : Colours.palette.m3outlineVariant
        activeFocusOnTab: !root.disabled
        Accessible.role: Accessible.ComboBox
        Accessible.name: triggerLabel.text
        Keys.onPressed: event => {
            if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space, Qt.Key_Down].includes(event.key)) {
                event.accepted = true;
                if (!event.isAutoRepeat && !root.disabled)
                    menu.open();
            }
        }
        StateLayer {
            color: Colours.palette.m3onSurface
            disabled: root.disabled
            onClicked: menu.open()
        }
        SharedWidgetToolTip {
            visible: triggerHover.hovered && !!root.triggerHelp && !menu.visible
            text: root.triggerHelp
        }
        HoverHandler {
            id: triggerHover
            enabled: !!root.triggerHelp
        }
        StyledText {
            id: triggerLabel
            anchors.left: parent.left
            anchors.right: triggerInfo.visible ? triggerInfo.left : triggerTrailing.visible ? triggerTrailing.left : chevron.left
            anchors.leftMargin: Tokens.padding.medium
            anchors.rightMargin: Tokens.padding.small
            anchors.verticalCenter: parent.verticalCenter
            text: root.multiple ? (root.selectedIds.length ? root.selectedIds.length + " selected" : root.placeholder) : (root.options.find(o => o.value === root.value)?.label || root.selectedLabel || root.placeholder)
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: root.disabled ? Colours.palette.m3outline : Colours.palette.m3onSurface
        }
        MaterialIcon {
            id: triggerInfo
            anchors.right: triggerTrailing.left
            anchors.rightMargin: Tokens.padding.extraSmall
            anchors.verticalCenter: parent.verticalCenter
            visible: !!root.current?.info
            text: "info"
            fill: 1
            color: Model.WARNING
            fontStyle: Tokens.font.icon.small
        }
        StyledText {
            id: triggerTrailing
            anchors.right: chevron.left
            anchors.rightMargin: Tokens.padding.small
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, trigger.width * 0.45)
            visible: text !== ""
            text: root.current?.trailing || ""
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font: Tokens.font.label.medium
            color: Colours.palette.m3onSurfaceVariant
        }
        MaterialIcon {
            id: chevron
            anchors.right: parent.right
            anchors.rightMargin: Tokens.padding.medium
            anchors.verticalCenter: parent.verticalCenter
            text: menu.visible ? "expand_less" : "expand_more"
            color: Colours.palette.m3onSurfaceVariant
            fontStyle: Tokens.font.icon.medium
        }
    }
    QQC.Popup {
        id: menu
        parent: trigger
        // mapToItem() does not notify when an enclosing flickable scrolls, so
        // a binding kept the position from before focus scrolled the form.
        function place() {
            if (!root.boundary) {
                listY = trigger.height;
                return;
            }
            anchor = trigger.mapToItem(root.boundary, 0, 0);
            listY = Math.max(-anchor.y, Math.min(trigger.height, root.boundary.height - anchor.y - listHeight));
        }
        onAboutToShow: place()
        onListHeightChanged: if (visible)
            place()
        property point anchor
        property real listY: trigger.height
        readonly property real listHeight: Math.min(root.boundary?.height || 540, 540, contentColumn.implicitHeight + padding * 2)
        // While the filters are open a press anywhere else closes only them.
        // Presses reach only the menu's own area, so it covers the whole panel
        // then, unseen: the insets keep the list where it is.
        readonly property bool covers: root.filtersOpen && !!root.boundary
        readonly property int beyond: 64
        leftInset: covers ? anchor.x + beyond : 0
        topInset: covers ? anchor.y + listY + beyond : 0
        rightInset: covers ? root.boundary.width - anchor.x - trigger.width + beyond : 0
        bottomInset: covers ? root.boundary.height - anchor.y - listY - listHeight + beyond : 0
        x: -leftInset
        y: listY - topInset
        width: trigger.width + leftInset + rightInset
        height: listHeight + topInset + bottomInset
        padding: root.Tokens.padding.medium
        leftPadding: padding + leftInset
        topPadding: padding + topInset
        rightPadding: padding + rightInset
        bottomPadding: padding + bottomInset
        modal: true
        focus: true
        // Escape goes through handleKey: it leaves the search first.
        closePolicy: QQC.Popup.CloseOnPressOutside
        function leaveFilters() {
            root.filtersOpen = false;
            list.forceActiveFocus();
        }
        // Omarchy's keys: the list has them first, "/" searches.
        function handleKey(event, editing) {
            const key = event.text.toLowerCase();
            if (event.key === Qt.Key_Escape || !editing && key === "q") {
                if (root.filtersOpen)
                    leaveFilters();
                else if (editing || root.query !== "") {
                    root.query = "";
                    list.forceActiveFocus();
                } else
                    close();
            } else if (!editing && root.searchable && event.text === "/")
                search.forceActiveFocus();
            else if (!editing && root.filterController && (event.key === Qt.Key_Right || key === "l")) {
                root.filtersOpen = true;
                viewOptions.focusFirst();
            } else if (event.key === Qt.Key_Down || !editing && key === "j")
                list.currentIndex = Math.min(list.count - 1, list.currentIndex + 1);
            else if (event.key === Qt.Key_Up || !editing && key === "k")
                list.currentIndex = Math.max(0, list.currentIndex - 1);
            else if ([Qt.Key_Return, Qt.Key_Enter].includes(event.key) || !editing && event.key === Qt.Key_Space) {
                const row = root.filtered[list.currentIndex];
                if (row && !event.isAutoRepeat)
                    root.select(row.value);
            } else
                return;
            event.accepted = true;
        }
        onOpened: {
            root.query = "";
            list.currentIndex = Math.max(0, root.filtered.findIndex(o => o.value === root.value));
            list.forceActiveFocus();
        }
        onClosed: {
            root.query = "";
            root.filtersOpen = false;
            if (root.alive && root.visible)
                trigger.forceActiveFocus();
        }
        // Raised like the shell's own menus. Those float over other windows;
        // this one lies on its panel, so the outline of the fields marks it.
        background: Elevation {
            radius: root.Tokens.rounding.medium
            level: 2
            StyledRect {
                anchors.fill: parent
                radius: parent.radius
                color: Colours.palette.m3surfaceContainerHigh
                border.width: 1
                border.color: Colours.palette.m3outline
            }
        }
        contentItem: Item {
            ColumnLayout {
                id: contentColumn
                anchors.fill: parent
                spacing: root.Tokens.spacing.small
                RowLayout {
                    id: searchRow
                    Layout.fillWidth: true
                    visible: root.searchable
                    spacing: root.Tokens.spacing.small
                    SharedWidgetFormField {
                        id: search
                        Layout.fillWidth: true
                        Layout.preferredHeight: filterButton.implicitHeight
                        topPadding: 0
                        bottomPadding: 0
                        hint: activeFocus ? "" : "To search press '/'"
                        text: root.query
                        onTextChanged: {
                            root.query = text;
                            list.currentIndex = 0;
                        }
                        Keys.priority: Keys.BeforeItem
                        Keys.onPressed: event => menu.handleKey(event, true)
                    }
                    // Only while something is hidden, as in Omarchy.
                    SharedWidgetCaption {
                        visible: root.filtered.length < root.totalCount
                        text: "(" + root.filtered.length + " of " + root.totalCount + ")"
                    }
                    SharedWidgetIconButton {
                        id: filterButton
                        visible: !!root.filterController
                        icon: "tune"
                        help: "Filter and sort folders"
                        // Marked while folders may be hidden or in another order.
                        isToggle: true
                        checked: !!root.filterController && !Model.defaultView(root.filterController.view)
                        onClicked: {
                            root.filtersOpen = !root.filtersOpen;
                            if (root.filtersOpen)
                                viewOptions.focusFirst();
                            else
                                list.forceActiveFocus();
                            // The shell's button flips by itself; the view decides.
                            Qt.callLater(() => filterButton.internalChecked = filterButton.checked);
                        }
                    }
                }
                // An empty list kept its last height, which pushed "No matches"
                // below the menu's background.
                StyledListView {
                    id: list
                    visible: root.filtered.length > 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    implicitHeight: Math.min(220, contentHeight)
                    clip: true
                    model: root.filtered
                    spacing: root.Tokens.spacing.extraSmall
                    keyNavigationEnabled: true
                    QQC.ScrollBar.vertical: StyledScrollBar {
                        flickable: list
                    }
                    // Omarchy's rows: one line, the state as a dot, its words on hover.
                    delegate: StyledRect {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property bool picked: root.multiple && root.selectedIds.includes(modelData.value)
                        width: ListView.view.width
                        implicitHeight: rowContent.implicitHeight + root.Tokens.padding.small * 2
                        radius: root.Tokens.rounding.small
                        color: ListView.isCurrentItem ? Colours.palette.m3secondaryContainer : "transparent"
                        Accessible.role: Accessible.ListItem
                        Accessible.name: modelData.label
                        StateLayer {
                            color: Colours.palette.m3onSurface
                            onClicked: {
                                list.currentIndex = row.index;
                                root.select(row.modelData.value);
                            }
                        }
                        // A state explains itself at its dot.
                        SharedWidgetToolTip {
                            visible: rowHover.hovered && !!text && !row.modelData.status
                            text: row.modelData.info || row.modelData.help || ""
                        }
                        HoverHandler {
                            id: rowHover
                        }
                        RowLayout {
                            id: rowContent
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: root.Tokens.padding.medium
                            anchors.rightMargin: root.Tokens.padding.medium
                            spacing: root.Tokens.spacing.small
                            MaterialIcon {
                                visible: root.multiple
                                text: row.picked ? "check_box" : "check_box_outline_blank"
                                color: row.picked ? Colours.palette.m3primary : Colours.palette.m3onSurfaceVariant
                                fontStyle: root.Tokens.font.icon.medium
                            }
                            StyledText {
                                Layout.fillWidth: true
                                text: row.modelData.label
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                            }
                            MaterialIcon {
                                visible: !!row.modelData.info
                                text: "info"
                                fill: 1
                                color: Model.WARNING
                                fontStyle: root.Tokens.font.icon.small
                            }
                            StyledText {
                                Layout.maximumWidth: row.width * 0.45
                                visible: !!row.modelData.trailing
                                text: row.modelData.trailing || ""
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                font: root.Tokens.font.label.medium
                                color: Colours.palette.m3onSurfaceVariant
                            }
                            Rectangle {
                                visible: !!row.modelData.status
                                implicitWidth: 7
                                implicitHeight: 7
                                radius: 3.5
                                color: Model.statusColour(Colours.palette, row.modelData.role)
                                // The dot alone is too small to hit.
                                Item {
                                    id: statusTarget
                                    // The row's handler decides: one in here
                                    // would take the highlight from the row.
                                    readonly property bool hovered: rowHover.hovered && contains(mapFromItem(row, rowHover.point.position))
                                    objectName: "statusTarget"
                                    anchors.centerIn: parent
                                    width: 15
                                    height: 15
                                    SharedWidgetToolTip {
                                        visible: statusTarget.hovered && !!row.modelData.help
                                        text: row.modelData.help || ""
                                    }
                                }
                            }
                        }
                    }
                    Keys.priority: Keys.BeforeItem
                    Keys.onPressed: event => menu.handleKey(event, false)
                }
                StyledText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    color: Colours.palette.m3onSurfaceVariant
                    visible: !root.filtered.length
                    text: "No matches"
                }
                SharedWidgetTextButton {
                    visible: root.multiple
                    caption: "Done"
                    onClicked: menu.close()
                }
                }
            // Omarchy's small window over the list, below its button. It stays
            // inside the menu's item, or the menu would take its clicks.
            Item {
                id: filtersLayer
                anchors.fill: parent
                visible: !!root.filterController && root.filtersOpen
                MouseArea {
                    anchors.fill: parent
                    anchors.leftMargin: -menu.leftPadding
                    anchors.topMargin: -menu.topPadding
                    anchors.rightMargin: -menu.rightPadding
                    anchors.bottomMargin: -menu.bottomPadding
                    hoverEnabled: true
                    onClicked: event => {
                        // Asked first: closing moves this area.
                        const searching = search.contains(mapToItem(search, event.x, event.y));
                        menu.leaveFilters();
                        if (searching)
                            search.forceActiveFocus();
                    }
                    onWheel: event => event.accepted = true
                }
                Elevation {
                    id: filtersCard
                    readonly property int inset: root.Tokens.padding.small
                    width: Math.min(parent.width, viewOptions.implicitWidth + inset * 2)
                    height: viewOptions.implicitHeight + inset * 2
                    readonly property real below: searchRow.height + contentColumn.spacing
                    // Without room below its button it stands beside it: a
                    // second click there closes it, so it must not lie on top.
                    x: parent.width - width - (y < below ? filterButton.width + searchRow.spacing : 0)
                    y: {
                        if (!root.boundary || !filtersLayer.visible)
                            return below;
                        const top = filtersLayer.mapToItem(root.boundary, 0, 0).y;
                        return Math.min(below, root.boundary.height - top - height - inset);
                    }
                    radius: root.Tokens.rounding.medium
                    level: 2
                    MouseArea {
                        anchors.fill: parent
                    }
                    StyledRect {
                        anchors.fill: parent
                        radius: parent.radius
                        color: Colours.palette.m3surfaceContainerHigh
                        border.width: 1
                        border.color: Colours.palette.m3outline
                    }
                    BodyTabFoldersViewOptions {
                        id: viewOptions
                        anchors.fill: parent
                        anchors.margins: filtersCard.inset
                        controller: root.filterController
                        onClosed: menu.leaveFilters()
                    }
                }
            }
        }
    }
    function select(id) {
        if (multiple)
            toggled(id);
        else {
            chosen(id);
            menu.close();
        }
    }
}
