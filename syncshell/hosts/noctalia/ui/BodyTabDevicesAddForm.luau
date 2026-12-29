local Palette = require("../controllers/ThemePaletteController.luau")
local Ui = require("./UiConstants.luau")
local Caption = require("./SharedWidgetCaption.luau")
local TextButton = require("./SharedWidgetTextButton.luau")
local FormField = require("./SharedWidgetFormField.luau")
local Validation = require("../models/FormModel.luau")
local Model = require("../models/PanelModel.luau")
local Dropdown = require("./SharedWidgetDropdown.luau")
local BodyFormHeader = require("./BodyFormHeader.luau")
local Form = {}

local function sourceSelector(controller, form)
    local rows = { { id = "", label = "Custom Device ID" } }
    local sources = { [""] = { id = "", name = "", address = "" } }
    for _, device in controller.snapshot.nearbyDevices or {} do
        local addresses = device.addresses or {}
        sources[device.id] = { id = device.id, name = "", address = addresses[1] or "" }
        table.insert(rows, { id = device.id, label = Model.shortDeviceId(device.id) .. (addresses[1] and (" · " .. addresses[1]) or "") })
    end
    form.nearbyEmpty = #rows == 1
    return ui.column({ gap = 4 }, {
        Caption.render("Device source"),
        Dropdown.render(controller, form, "device-source", "Device source", rows, form.sourceId or "", function(id)
            local source = sources[id]
            form.sourceId, form.deviceId, form.address = id, id, source.address or ""
            form.sourceRevision = (form.sourceRevision or 0) + 1
            -- As Omarchy, this selector stays active with only its custom row.
        end, { openable = true }),
    })
end

function Form.render(controller, form)
    local children = { BodyFormHeader.render(controller, "ADD REMOTE DEVICE"), sourceSelector(controller, form) }
    table.insert(children, FormField.render(controller, form, "deviceId", "Device ID", { focus = true,
        enabled = not form.sourceId or form.sourceId == "",
        revision = form.sourceRevision, placeholder = "XXXXXXX-XXXXXXX-XXXXXXX-XXXXXXX-..." }))
    if form.nearbyEmpty then
        table.insert(children, ui.row({ gap = 4, align = "center" }, {
            ui.glyph({ name = "alert-triangle", size = Ui.caption, color = Palette.roles.warning }),
            Caption.hint("No nearby device found. Use the device ID.", Palette.roles.warning),
        }))
    end
    table.insert(children, FormField.render(controller, form, "name", "Remote Device Name", {
        revision = form.sourceRevision,
        placeholder = "Optional; adopted from the remote when empty" }))
    table.insert(children, TextButton.render(controller:actionLabel("device.add", "ADD REMOTE DEVICE", "ADDING..."), function() controller:submitForm() end,
        Model.validDeviceId(Validation.deviceId(form.deviceId)) and not controller:busy() and controller.status.ready, "outline", "submit-device"))
    return ui.column({ gap = 8 }, children)
end

return Form
