local ViewOptions = require("./BodyTabFoldersViewOptions.luau")
local Model = require("../models/PanelModel.luau")
local Dropdown = require("./SharedWidgetDropdown.luau")
local Selector = {}

function Selector.render(controller)
    local v, snapshot = controller.view, controller.snapshot
    local selected = Model.find(snapshot.folders, v.folderId)
    -- A closed list needs no rows, and hundreds of them on every frame of the
    -- busy animation exceed the host's CPU budget.
    local open = ((v.selectors or {}).folder or {}).open
    local rows = open and Model.folderRows(snapshot, v, controller:rescanState()) or {}
    for _, row in rows do
        row.role = Model.folderStateRole(row.state)
        row.description = Model.folderStateHelp(row.state)
    end
    local node = Dropdown.render(controller, v, "folder", "Folder", rows, v.folderId, function(id) v.folderId = id end, {
        selectedLabel = selected and Model.folderLabel(selected), detached = true,
        openable = #(snapshot.folders or {}) > 1,
        help = "Select a configured folder,\nincluding unshared folders",
        query = v.search, filtered = true, onSearch = function(text) v.search = text end,
        accessory = function() return ViewOptions.trigger(controller, #rows, #(snapshot.folders or {})) end,
        onRight = function() v.filtersOpen, v.optionsCursor = true, 1; controller:save() end,
        holdsKeys = function() return v.filtersOpen end,
        -- The popup belongs to the list, so it never outlives one.
        onOpen = function() v.filtersOpen = false end,
    })
    -- After the list, whose keys it takes over.
    if controller.dropdownList then controller.viewOptions = ViewOptions.render(controller) end
    return node
end

return Selector
