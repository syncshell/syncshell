import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

// The field that opens a list, as ii's own StyledComboBox: a filled pill with
// an arrow at its end.
NativeButton {
    id: root
    // Beside the choice, for example whom an invitation is from.
    property string detail: ""
    property bool info: false
    property color infoColor: "transparent"
    onAccent: false
    implicitWidth: content.implicitWidth + leftPadding + rightPadding
    implicitHeight: 40
    horizontalPadding: 16
    buttonRadius: height / 2
    colBackground: Appearance.colors.colSecondaryContainer
    colBackgroundHover: Appearance.colors.colSecondaryContainerHover
    colRipple: Appearance.colors.colSecondaryContainerActive
    colBackgroundToggled: Appearance.colors.colSecondaryContainer
    colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
    colRippleToggled: Appearance.colors.colSecondaryContainerActive
    contentItem: RowLayout {
        id: content
        spacing: 8
        StyledText {
            Layout.fillWidth: true
            font.pixelSize: root.pixelSize
            color: Appearance.colors.colOnSecondaryContainer
            text: root.label
            textFormat: Text.PlainText
            elide: Text.ElideRight
        }
        NativeSymbol {
            visible: root.info
            name: "info"
            size: 14
            color: root.infoColor
        }
        StyledText {
            visible: root.detail !== ""
            Layout.maximumWidth: root.width * 0.45
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.colors.colOnSecondaryContainer
            opacity: 0.7
            text: root.detail
            textFormat: Text.PlainText
            elide: Text.ElideRight
        }
        MaterialSymbol {
            text: "keyboard_arrow_down"
            iconSize: Appearance.font.pixelSize.larger
            color: Appearance.colors.colOnSecondaryContainer
            rotation: root.toggled ? 180 : 0
        }
    }
}
