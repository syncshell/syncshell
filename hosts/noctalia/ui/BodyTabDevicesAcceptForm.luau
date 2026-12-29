local Ui = require("./UiConstants.luau")
local Caption = require("./SharedWidgetCaption.luau")
local TextButton = require("./SharedWidgetTextButton.luau")
local Model = require("../models/PanelModel.luau")
local BodyFormHeader = require("./BodyFormHeader.luau")
local IdCopyButton = require("./SharedWidgetIdCopyButton.luau")
local Form = {}

local function inline(caption, value)
    return ui.row({ gap = 8, align = "center" }, { Caption.render(caption), value })
end

-- Omarchy's accept form keeps each caption beside its value.
function Form.render(controller, form)
    local children = {
        BodyFormHeader.render(controller, "ACCEPT REMOTE DEVICE REQUEST"),
        inline("Name", ui.input({ key = "form-" .. tostring(form.token) .. "-name-" .. tostring(form.sourceRevision or 0), value = form.name or "",
            placeholder = "Optional name", focus = true, height = Ui.field, fontSize = Ui.body, flexGrow = 1, enabled = not controller:busy(),
            onChange = function(value) form.name = value; controller:save() end })),
    }
    if form.address and form.address ~= "" then
        table.insert(children, inline("Observed address", ui.label({ text = Model.shortPath(form.address, 36), color = "on_surface", fontSize = Ui.caption, maxLines = 1, flexGrow = 1, textAlign = "end" })))
    end
    table.insert(children, inline("Device ID", ui.row({ gap = 6, align = "center", flexGrow = 1 }, {
        ui.label({ text = Model.middlePath(form.deviceId, 40), fontSize = Ui.caption, maxLines = 1, flexGrow = 1, textAlign = "end" }),
        IdCopyButton.render(controller, form.deviceId, "Copy device ID", "Copy device ID", "Device ID copied", Ui.caption),
    })))
    table.insert(children, TextButton.render(controller:actionLabel("device.add", "ACCEPT REMOTE DEVICE REQUEST", "ACCEPTING..."),
        function() controller:submitForm() end, not controller:busy() and controller.status.ready, "outline", "submit-device"))
    return ui.column({ gap = 8 }, children)
end

return Form
