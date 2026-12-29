local BodyTabFoldersAddForm = require("./BodyTabFoldersAddForm.luau")
local AddDeviceForm = require("./BodyTabDevicesAddForm.luau")
local BodyTabDevicesAcceptForm = require("./BodyTabDevicesAcceptForm.luau")
local BodyTabFoldersShareForm = require("./BodyTabFoldersShareForm.luau")
local BodyTabDevicesFoldersForm = require("./BodyTabDevicesFoldersForm.luau")
local SettingsPage = require("./SettingsPage.luau")
local SettingsMenu = require("./SettingsMenu.luau")
local SettingsSelfRemovalSteps = require("./SettingsSelfRemovalSteps.luau")
-- A form replaces the page here: this host has no surface beside the panel.
local BodyFormSideCard = {}

function BodyFormSideCard.render(controller, form)
    if form.kind == "settings" then
        if form.page == "webui" then return SettingsPage.render(controller) end
        if form.page == "removal" then return SettingsSelfRemovalSteps.render(controller) end
        return SettingsMenu.render(controller)
    end
    if form.kind == "addFolder" then return BodyTabFoldersAddForm.render(controller, form) end
    if form.kind == "addDevice" then return AddDeviceForm.render(controller, form) end
    if form.kind == "acceptDevice" then return BodyTabDevicesAcceptForm.render(controller, form) end
    if form.kind == "sharing" then return BodyTabFoldersShareForm.render(controller, form) end
    if form.kind == "deviceFolders" then return BodyTabDevicesFoldersForm.render(controller, form) end
    error("unknown form " .. tostring(form.kind))
end

return BodyFormSideCard
