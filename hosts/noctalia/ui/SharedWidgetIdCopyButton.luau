local Ui = require("./UiConstants.luau")
local IdCopyButton = {}

-- Copies an ID: the same glyph and "ID" everywhere, only the font size and the
-- height that goes with it differ. Not a native button: at the header's size
-- that one drops its glyph below the text.
function IdCopyButton.render(controller, value, key, help, notice, fontSize)
    local size, known = fontSize or Ui.body, value ~= nil and value ~= ""
    return ui.row({ key = key, gap = Ui.iconGap, align = "center", height = size + 8, paddingH = size // 2, radius = 4,
        border = "outline_variant", borderWidth = 1, opacity = known and 1 or 0.5, tooltip = help,
        onClick = known and function() controller:copy(value, notice or "ID copied") end or nil }, {
        ui.glyph({ name = "copy", size = size, color = "on_surface" }),
        ui.label({ text = "ID", color = "on_surface", fontSize = size, maxLines = 1 }),
    })
end

return IdCopyButton
