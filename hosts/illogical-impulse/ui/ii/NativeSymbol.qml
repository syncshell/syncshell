import qs.modules.common.widgets

MaterialSymbol {
    property string name: ""
    property real size: 16
    text: ({
            info: "info"
        })[name] || ""
    iconSize: size
}
