local Ui = require("./UiConstants.luau")
local Palette = require("../controllers/ThemePaletteController.luau")
local BusyIcon = {}

-- Omarchy's busy animation. The host cannot rotate a node, so spinning steps
-- through rotated copies of the icon, one turn per 900 ms.
local frames = 16
local turnMs = 900

function BusyIcon.spin(controller, shape, role, fallback, size)
    size = size or Ui.body
    local index = math.floor(controller.host.nowMs() / (turnMs / frames)) % frames
    local path = Palette.spinFrame(controller.host, shape, role, index, frames)
    if path then return ui.image({ path = path, width = size, height = size }) end
    return ui.glyph({ name = fallback, size = size, color = role })
end

return BusyIcon
