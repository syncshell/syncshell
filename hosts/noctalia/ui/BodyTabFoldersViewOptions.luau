local Caption = require("./SharedWidgetCaption.luau")
local Layout = require("./SharedWidgetLayout.luau")
local TextButton = require("./SharedWidgetTextButton.luau")
local Checkbox = require("./SharedWidgetCheckbox.luau")
local IconButton = require("./SharedWidgetIconButton.luau")
local Dropdown = require("./SharedWidgetDropdown.luau")
local Options = {}
-- Right-aligned under the filter button of the open list; `top` is that button's
-- lower edge below the header. The panel stays tall enough for the window.
Options.place = { width = 270, height = 272, right = 7, top = 117 }

function Options.trigger(controller, shown, total)
    local v = controller.view
    local changed = v.sort ~= "name"
    for _, enabled in v.filters do changed = changed or not enabled end
    -- As in Omarchy, the button stands out while the view is not the default.
    local children = { IconButton.render("folder-filters", "adjustments-horizontal", function()
        v.filtersOpen, v.optionsCursor = not v.filtersOpen, 1; controller:save()
    end, true, changed and "secondary" or nil, "Filter and sort folders") }
    controller.filterCount = shown < total and ("(" .. tostring(shown) .. " of " .. tostring(total) .. ")") or ""
    if shown < total then
        table.insert(children, ui.row({ key = "folder-filter-count", onClick = v.filtersOpen and function() v.filtersOpen = false; controller:save() end or nil }, {
            Caption.hint(controller.filterCount),
        }))
    end
    return ui.row({ gap = 6, align = "center" }, children)
end

-- The host has no overlay, but a moved node is drawn and clicked where it lands:
-- a point beside the body carries a cover, whose click closes only this window,
-- and the window itself.
function Options.float(controller, body, options)
    local place, count = Options.place, #controller.filterCount
    local function point(key, x, y, node)
        return ui.column({ key = key, width = 1, height = 1, align = "start", translateX = x, translateY = y }, { node })
    end
    -- The negative gap takes back the point's own pixel.
    return ui.row({ key = "view-options-layer", flexGrow = 1, gap = -1 }, {
        ui.column({ flexGrow = 1, minWidth = 0, gap = 8, minHeight = place.top + place.height }, body),
        point("view-options-cover", -400, -400, ui.row({ key = "Close view options", width = 400, height = 1400,
            onClick = function() controller.view.filtersOpen = false; controller:save() end }, {})),
        -- The search field ends left of the button and the count beside it.
        point("view-options-search", -400 - place.right - 34 - (count > 0 and 6 + 5 * count or 0), place.top - 31, ui.row({ key = "Search folders", width = 400, height = 30,
            onClick = function()
                controller.view.selectors.folder.searchNext = true
                controller.view.filtersOpen = false; controller:save()
            end }, {})),
        point("view-options-window", -place.width - place.right, place.top, options),
    })
end

-- Omarchy's popup keys: j and k change row and wrap, h and l change column in
-- the filter grid. Choices 1-6 form that grid, 7-9 are the sort and 10 is Reset.
local function step(index, move)
    if move == "cursor-left" or move == "cursor-right" then
        if index > 6 then return index end
        return index % 2 == 1 and index + 1 or index - 1
    elseif move == "cursor-down" then
        if index >= 10 then return 1 end
        if index <= 6 then return index + 2 <= 6 and index + 2 or 7 end
        return index + 1
    elseif move == "cursor-up" then
        if index <= 2 then return 10 end
        if index <= 6 then return index - 2 end
        return index == 7 and 5 or index - 1
    end
    return index
end

function Options.render(controller)
    local v = controller.view
    if not v.filtersOpen then return nil end
    local cursor = v.optionsCursor or 1
    local actions, nodes = {}, {}
    local function choice(node, action)
        table.insert(actions, action); table.insert(nodes, node)
        local index = #nodes
        node.props.fill = index == cursor and "on_surface/0.18" or "#00000000"
        node.props.onHover = function(hovered)
            if hovered == "true" and v.optionsCursor ~= index then v.optionsCursor = index; controller:save() end
        end
        return node
    end
    local children = { Caption.render("VIEW OPTIONS") }
    local all, any = true, false
    for _, enabled in v.filters do all = all and enabled; any = any or enabled end
    local help = { ready = "Synced or newly linked", active = "Currently syncing or scanning", errors = "Needs attention",
        paused = "Syncing is paused", unknown = "Current status is unavailable" }
    local function toggleAll()
        for key in v.filters do v.filters[key] = not all end
        controller:save()
    end
    local rows = { { choice(Checkbox.render("filter-all", "All", all, toggleAll, true, "Show every folder", nil, nil, any and not all), toggleAll) } }
    for index, key in { "ready", "active", "errors", "paused", "unknown" } do
        local function toggle() v.filters[key] = not v.filters[key]; controller:save() end
        local cell = choice(Checkbox.render("filter-" .. key, string.upper(string.sub(key, 1, 1)) .. string.sub(key, 2), v.filters[key],
            toggle, true, help[key]), toggle)
        if index % 2 == 1 then table.insert(rows[#rows], cell) else table.insert(rows, { cell }) end
    end
    for _, cells in rows do table.insert(children, ui.row({ gap = 8 }, cells)) end
    table.insert(children, Layout.separator())
    table.insert(children, Caption.render("SORT"))
    for _, mode in { { "name", "Name A-Z", "Sort folder names alphabetically" }, { "active", "Active first", "Put syncing and scanning folders first" },
        { "errors", "Errors first", "Put folders needing attention first" } } do
        local function pick() v.sort = mode[1]; controller:save() end
        table.insert(children, ui.row({}, { choice(Checkbox.render("sort-" .. mode[1], mode[2], v.sort == mode[1], pick, true, mode[3], true), pick) }))
    end
    local function reset()
        for key in v.filters do v.filters[key] = true end
        v.sort = "name"
        controller:save()
    end
    table.insert(actions, reset)
    table.insert(children, Layout.separator())
    table.insert(children, ui.row({ justify = "end" }, {
        TextButton.render("Reset defaults", reset, true, cursor == 10 and "default" or "outline", "Reset", "Show all folders\nand sort by name"),
    }))
    controller.navigation = function(chord, raw)
        if chord == "Alt+Left" then v.filtersOpen = false; controller:save(); return true end
        if chord == "Alt+Return" then actions[cursor](); return true end
        local move = raw == "Alt+Down" and "cursor-down" or (raw == "Alt+Up" and "cursor-up" or raw)
        v.optionsCursor = step(cursor, move); controller:save()
        return true
    end
    return Dropdown.surface("view-options", children, { width = Options.place.width, height = Options.place.height, padding = 8, fill = "surface_container_high" })
end

return Options
