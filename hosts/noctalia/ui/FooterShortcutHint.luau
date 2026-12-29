local Ui = require("./UiConstants.luau")
local Model = require("../models/PanelModel.luau")
local Palette = require("../controllers/ThemePaletteController.luau")
local FooterShortcutHint = {}

local function text(value, color)
    return ui.label({ text = value, color = color, fontSize = Ui.caption, maxLines = 1 })
end

local function shortcut(key, rest, off)
    return ui.row({ gap = 0, align = "center" }, { text("[" .. key .. "]", off and "on_surface_variant" or Palette.roles.warning), text(rest, "on_surface_variant") })
end
FooterShortcutHint.shortcut = shortcut

-- The buttons above carry their own keys: w, t and g.
function FooterShortcutHint.render(controller)
    local s = controller.snapshot
    -- Only s works before Syncthing is installed.
    local missing = not (s.connection or {}).online and Model.syncthingMissing(controller.status, s)
    return ui.row({ key = "shortcut-hint", gap = 12, align = "center", justify = "center" }, {
        shortcut("r", "escan", missing), shortcut("p", "ause/continue", missing), shortcut("s", "ettings"),
    })
end

return FooterShortcutHint
