local Ui = require("./UiConstants.luau")
local Actions = require("../models/ActionModel.luau")
local Confirm = {}

-- No overlay exists in this host: the body gives way to the dialog while the
-- rest of the panel is dimmed and inert, as in Omarchy's modal.
function Confirm.dim(node)
    if node.type == "button" or node.type == "toggle" or node.type == "input" then node.props.enabled = false end
    node.props.onClick = nil
    for _, child in node.children do Confirm.dim(child) end
    return node
end

function Confirm.render(controller)
    local confirm = controller.view.confirm
    local words = confirm.answers or Actions.answers[confirm.action]
    -- As Noctalia's own dialogs: cancel left and outlined, the action right and
    -- filled with the accent. The chosen answer has the bright frame.
    local function answer(key, text, chosen, callback, action)
        -- The command window sends nothing, so nothing has to finish first.
        local enabled = confirm.copy ~= nil or not controller:busy()
        return ui.row({ key = key, height = Ui.control, flexGrow = 1, minWidth = 0, align = "center", justify = "center", radius = 3, borderWidth = 1,
            border = chosen and "on_surface" or action and "primary" or "outline_variant",
            fill = action and "primary" or chosen and "on_surface/0.08" or "#00000000",
            opacity = enabled and 1 or 0.5, onClick = enabled and callback or nil },
            { ui.label({ text = text, color = action and "on_primary" or "on_surface", fontSize = Ui.caption, maxLines = 1 }) })
    end
    local message = ui.label({ text = confirm.message, fontSize = Ui.body, maxLines = 0, maxWidth = Ui.dialogText })
    if confirm.link then
        message = ui.column({ gap = 2 }, { message, ui.row({ key = "confirmation-link", onClick = function() controller:openAppPage() end,
            fill = confirm.choice == "link" and "primary/0.22" or "#00000000" },
            { ui.label({ text = confirm.link, color = "primary", fontSize = Ui.body, maxLines = 1 }) }) })
    end
    return ui.column({ key = "confirmation", gap = 12, padding = 12, radius = 4, border = "primary", borderWidth = 1 }, {
        message,
        ui.row({ gap = 8 }, {
            answer("confirmation-cancel", words[2] or "Cancel", confirm.choice == "cancel", function() controller:cancel() end),
            answer("confirmation-accept", words[1], confirm.choice == "accept", function() controller:acceptConfirmation() end, true),
        }),
    })
end

Confirm.label = Actions.label

return Confirm
