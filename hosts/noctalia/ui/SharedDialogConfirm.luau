local Ui = require("./UiConstants.luau")
local Actions = require("../models/ActionModel.luau")
local Confirm = {}

-- The button names the action, the other one what stays.
local answers = {
    ["folder.dismiss-pending"] = { "Reject request", "Keep request" },
    ["device.dismiss-pending"] = { "Dismiss request", "Keep request" },
    ["device.remove"] = { "Remove device" },
    ["folder.pause"] = { "Unlink" },
    ["folder.resume"] = { "Link" },
    ["folder.forget"] = { "Forget" },
    ["folder.add-existing"] = { "Create and add" },
    -- Asked only for a request whose folder is already here.
    ["folder.set-sharing"] = { "Share" },
    ["webui.remove-profile"] = { "Restore" },
}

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
    local words = answers[confirm.action]
    -- As Noctalia's own dialogs: cancel left and outlined, the action right and
    -- filled with the accent. The chosen answer has the bright frame.
    local function answer(key, text, chosen, callback, action)
        local enabled = not controller:busy()
        return ui.row({ key = key, height = Ui.control, flexGrow = 1, minWidth = 0, align = "center", justify = "center", radius = 3, borderWidth = 1,
            border = chosen and "on_surface" or action and "primary" or "outline_variant",
            fill = action and "primary" or chosen and "on_surface/0.08" or "#00000000",
            opacity = enabled and 1 or 0.5, onClick = enabled and callback or nil },
            { ui.label({ text = text, color = action and "on_primary" or "on_surface", fontSize = Ui.caption, maxLines = 1 }) })
    end
    return ui.column({ key = "confirmation", gap = 12, padding = 12, radius = 4, border = "primary", borderWidth = 1 }, {
        ui.label({ text = confirm.message, fontSize = Ui.body, maxLines = 0, maxWidth = Ui.dialogText }),
        ui.row({ gap = 8 }, {
            answer("confirmation-cancel", words[2] or "Cancel", confirm.choice ~= "accept", function() controller:cancel() end),
            answer("confirmation-accept", words[1], confirm.choice == "accept", function() controller:acceptConfirmation() end, true),
        }),
    })
end

Confirm.label = Actions.label

return Confirm
