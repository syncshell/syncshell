import qs.modules.common.widgets

MaterialSymbol {
    property string name: ""
    property real size: 16
    text: ({
            info: "info",
            folder: "folder",
            copy: "content_copy",
            check: "check",
            computer: "computer",
            refresh: "refresh",
            "chevron-down": "expand_more",
            "chevron-up": "expand_less"
        })[name] || ""
    iconSize: size
}
