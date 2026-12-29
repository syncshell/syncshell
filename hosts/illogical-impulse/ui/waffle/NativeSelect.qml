import QtQuick
import QtQuick.Layouts
import qs.modules.waffle.looks

// The field that opens a list. Waffle has none of its own: this is its
// WBorderedButton with the arrow of Windows' combo boxes.
NativeButton {
    id: root
    // Beside the choice, for example whom an invitation is from.
    property string detail: ""
    property bool info: false
    property color infoColor: "transparent"
    onAccent: false
    implicitWidth: content.implicitWidth + leftPadding + rightPadding
    implicitHeight: 34
    colBackground: Looks.colors.bg2
    colBackgroundHover: Looks.colors.bg2Hover
    colBackgroundActive: Looks.colors.bg2Active
    colBackgroundToggled: Looks.colors.bg2Active
    colBackgroundToggledHover: Looks.colors.bg2Active
    colBackgroundToggledActive: Looks.colors.bg2Active
    border.color: checked ? Looks.colors.accent : Looks.colors.bg2Border
    border.width: 1
    contentItem: RowLayout {
        id: content
        spacing: 8
        opacity: root.enabled ? 1 : 0.4
        WText {
            Layout.fillWidth: true
            text: root.label
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font: root.font
        }
        NativeSymbol {
            visible: root.info
            name: "info"
            size: 14
            color: root.infoColor
        }
        WText {
            visible: root.detail !== ""
            Layout.maximumWidth: root.width * 0.45
            color: Looks.colors.subfg
            text: root.detail
            textFormat: Text.PlainText
            elide: Text.ElideRight
        }
        FluentIcon {
            icon: root.checked ? "chevron-up" : "chevron-down"
            implicitSize: 14
            color: Looks.colors.subfg
        }
    }
}
