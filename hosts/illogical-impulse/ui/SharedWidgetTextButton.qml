import QtQuick

Item {
    id: root
    required property var style
    property string selectionState: ""
    property bool iconOnly: false
    property string actionIcon: "refresh"
    property string text: ""
    // The key that does the same, in front of the text: "[w]" and "ebUI".
    property string keyText: ""
    // Neither holds markup of its own.
    property bool underlined: false
    readonly property string richText: busy ? "" : underlined ? "<u>" + text + "</u>" : keyText === "" ? "" : (enabled && !dimmed ? '<font color="' + style.colorFor("warning") + '">' + keyText + "</font>" : keyText) + text
    // Looks disabled, but a click still says why.
    property bool dimmed: false
    property string accessibleLabel: keyText + text
    property string help: ""
    property bool busy: false
    property string busyText: "Working…"
    property string tone: "foreground"
    // Omarchy's footer buttons turn to the warning colour while they work.
    property string busyTone: tone
    property string disabledReason: ""
    readonly property bool navigationControl: true
    objectName: text.toLowerCase().replace(/[^a-z0-9]+/g, "-")
    Accessible.name: accessibleLabel
    Accessible.description: enabled ? help : disabledReason || help
    property bool selected: false
    property bool leftAlign: false
    // Without the family's own padding, for low rows and long captions.
    property bool compact: false
    // None for a link within a line, as on Omarchy.
    property int compactPadding: 6
    // Drawn right after the word, as on Omarchy's More.
    property string trailingSymbol: ""
    // Before the word, as on Omarchy's cards.
    property string leadingSymbol: ""
    property int symbolGap: 8
    // Of an icon alone or before the word; 0 is the family's own size.
    property int symbolSize: 0
    // The family's field for a list, with an arrow, and a dim word at its end.
    property bool field: false
    // "accent" for the action of a question, "tonal" for its safe answer.
    property string fill: ""
    property string detail: ""
    property bool info: false
    // A type role (secondary, caption) for compact rows; the family default otherwise.
    property string size: ""
    signal clicked(var source)
    signal alternate
    readonly property alias item: content.item
    Loader {
        id: content
        anchors.fill: parent
        sourceComponent: root.iconOnly ? root.style.iconButton : root.field ? root.style.select : root.style.button
    }
    implicitWidth: item ? item.implicitWidth : 0
    implicitHeight: item ? item.implicitHeight : 0
    function focusControl() {
        if (item)
            item.forceActiveFocus();
    }
    Binding {
        target: root.item
        property: "label"
        value: root.busy ? root.busyText : root.text
    }
    Binding {
        target: root.item
        property: "help"
        value: !root.enabled ? root.disabledReason || root.help : root.help
    }
    Binding {
        target: root.item
        property: "selected"
        value: root.selected || root.fill === "accent"
    }
    // Busy controls stay readable, as on Omarchy, and ignore input instead.
    Binding {
        target: root.item
        property: "enabled"
        value: root.enabled
    }
    Binding {
        target: root.item
        property: "busy"
        value: root.busy
    }
    Binding {
        target: root.item
        property: "actionIcon"
        value: root.actionIcon
        when: root.iconOnly
    }
    Binding { target: root.item; property: "symbolSize"; value: root.symbolSize; when: root.iconOnly }
    Binding { target: root.item; property: "leadingSize"; value: root.symbolSize; when: !root.iconOnly && !root.field && root.symbolSize > 0 }
    Binding { target: root.item; property: "contentColor"; value: root.style.colorFor(root.busy ? root.busyTone : root.tone) }
    Binding { target: root.item; property: "destructive"; value: root.tone === "danger" }
    Binding { target: root.item; property: "richText"; value: root.richText; when: !root.iconOnly && !root.field }
    Binding { target: root.item; property: "dimmed"; value: root.dimmed; when: !root.iconOnly && !root.field }
    Binding { target: root.item; property: "tonal"; value: root.fill === "tonal"; when: root.fill !== "" }
    Binding { target: root.item; property: "selectionState"; value: root.selectionState; when: !root.iconOnly }
    SharedWidgetDisabledHelp {
        control: root
        style: root.style
        text: root.disabledReason || root.help
    }
    Binding { target: root.item; property: "accessibleLabel"; value: root.accessibleLabel }
    Binding { target: root.item; property: "verticalPadding"; value: 0; when: root.compact }
    Binding { target: root.item; property: "horizontalPadding"; value: root.compactPadding; when: root.compact }
    Binding { target: root.item; property: "leftAlign"; value: root.leftAlign; when: !root.iconOnly }
    Binding { target: root.item; property: "leadingSymbol"; value: root.leadingSymbol; when: !root.iconOnly }
    Binding { target: root.item; property: "symbolGap"; value: root.symbolGap; when: !root.iconOnly && !root.field }
    Binding { target: root.item; property: "detail"; value: root.detail; when: root.field }
    Binding { target: root.item; property: "info"; value: root.info; when: root.field }
    Binding { target: root.item; property: "infoColor"; value: root.style.colorFor("warning"); when: root.field }
    Binding { target: root.item; property: "trailingSymbol"; value: root.trailingSymbol; when: !root.iconOnly }
    Binding { target: root.item; property: "pixelSize"; value: root.style.fontSize(root.size); when: !root.iconOnly && root.size !== "" }
    // Waffle's own button takes its label's size from here.
    Binding { target: root.item; property: "font.pixelSize"; value: root.style.fontSize(root.size); when: !root.iconOnly && (root.size === "caption" || root.size === "body") }
    Connections {
        target: root.item
        function onActivated() {
            if (!root.busy)
                root.clicked(root);
        }
        function onAlternate() {
            root.alternate();
        }
    }
}
