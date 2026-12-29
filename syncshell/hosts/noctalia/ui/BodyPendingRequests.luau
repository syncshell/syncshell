local Caption = require("./SharedWidgetCaption.luau")
local Dropdown = require("./SharedWidgetDropdown.luau")
local IconButton = require("./SharedWidgetIconButton.luau")
local Model = require("../models/PanelModel.luau")
local Palette = require("../controllers/ThemePaletteController.luau")
-- Both tabs use Omarchy's pending request row: selector, accept, reject.
local BodyPendingRequests = {}

function BodyPendingRequests.render(controller)
    local snapshot, v = controller.snapshot, controller.view
    local connection = snapshot.connection or {}
    local busy = controller:busy()
    local devices = v.section == "devices"
    local rows = devices and Model.pendingDeviceRows(snapshot) or Model.pendingFolderRows(snapshot)
    if #rows == 0 then return nil end
    v.invitationSelected = v.invitationSelected or {}
    local selected = rows[1]
    for _, row in rows do if row.id == v.invitationSelected[v.section] then selected = row end end
    return ui.column({ key = "invitations-" .. v.section, gap = 6 }, {
        Caption.render(devices and "PENDING DEVICE REQUESTS" or "PENDING FOLDER REQUESTS"),
        ui.row({ gap = 6, align = "start" }, {
            ui.column({ flexGrow = 1, minWidth = 0 }, {
                Dropdown.render(controller, v, "invitation-" .. v.section, "Pending request", rows, selected.id,
                    function(id) v.invitationSelected[v.section] = id end, { help = selected.help }),
            }),
            IconButton.render("Accept", "check", function()
                if devices then controller:openForm("acceptDevice", selected.device)
                else controller:openForm("acceptFolder", { id = selected.folderId, deviceId = selected.deviceId, label = selected.offer.label ~= "" and selected.offer.label or selected.folderId }) end
            end, not busy and (devices or connection.online == true), nil, devices and "Accept remote device request" or "Accept folder request", nil, Palette.roles.success),
            IconButton.render("Dismiss", "x", function()
                if devices then
                    controller:requestConfirmation("Dismiss pending request from " .. selected.confirmName .. "?\n\nIt can reappear if the device connects again.",
                        "device.dismiss-pending", { deviceId = selected.id })
                else
                    controller:requestConfirmation("Reject folder request for " .. selected.confirmName .. "?\n\nThe folder is not added, and this device will not offer it again.",
                        "folder.dismiss-pending", { folderId = selected.folderId, pendingDeviceId = selected.deviceId })
                end
            end, not busy and (devices or connection.online == true), nil, devices and "Dismiss incoming device request" or "Reject folder request", nil, "error"),
        }),
    })
end

return BodyPendingRequests
