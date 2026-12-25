import QtQuick

// Shares the text button wrapper; iconOnly loads the family's icon button.
// Omarchy's toolbar buttons are squares as high as the list beside them.
SharedWidgetTextButton {
    id: root
    property bool square: true
    iconOnly: true
    implicitWidth: square ? style.controlHeight : item ? item.implicitWidth : 0
    implicitHeight: square ? style.controlHeight : item ? item.implicitHeight : 0
}
