local Ui = require("./UiConstants.luau")
local Caption = require("./SharedWidgetCaption.luau")
local Layout = require("./SharedWidgetLayout.luau")
local Palette = require("../controllers/ThemePaletteController.luau")
local Model = require("../models/PanelModel.luau")
local Dropdown = {}

-- The host's own menu surface: this list has no overlay, so its fill and line
-- must set it off from the panel.
function Dropdown.surface(key, children, extra)
    local props = { key = key, gap = 6, padding = 4, radius = 9, fill = "surface_container", border = "outline_variant", borderWidth = 1 }
    for name, value in extra or {} do props[name] = value end
    return Layout.column(props, children)
end

-- The host only puts a tooltip below its node and gives a plugin no say. The
-- node that carries it is therefore a point above the dot, higher by the
-- tooltip's own height, and the square the pointer meets is its child, moved
-- back down. The dot stays outside: the host stops drawing what belongs to a
-- point that has scrolled out of the list.
local tooltipRise = 38
local function statusDot(key, color, help, hover)
    local dot, square = Ui.statusDot, Ui.statusSquare
    local margin = (square - dot) / 2
    return ui.row({ width = dot, height = dot, align = "start" }, {
        ui.box({ width = dot, height = dot, radius = dot / 2, fill = color }),
        ui.row({ key = key, width = 1, height = 1, align = "start", tooltip = help, onHover = hover, translateX = -(dot + 1) / 2, translateY = -margin - tooltipRise }, {
            ui.row({ width = square, height = square, translateX = -(square - 1) / 2, translateY = tooltipRise }, {}),
        }),
    })
end

-- Longer lists scroll, and only the keyboard moves the view: a row that jumps
-- under a hovering pointer would be a trap. Rows far outside the view are only
-- empty height, as building hundreds of them exceeds the host's CPU budget.
local built, margin = 40, 16
function Dropdown.results(controller, state, key, count, build, visible, rowHeight, cursor)
    local rows, step = {}, rowHeight + 2
    if count <= visible then
        for index = 1, count do table.insert(rows, (build(index))) end
        return ui.column({ key = key, gap = 2 }, rows)
    end
    local top = state.top or 1
    if state.reveal and (cursor < top or cursor >= top + built) then top = cursor - margin end
    top = math.clamp(top, 1, math.max(1, count - built + 1))
    state.top = top
    local last, reveal = math.min(count, top + built - 1), nil
    if top > 1 then table.insert(rows, ui.box({ key = "above", height = (top - 1) * step - 2, fill = "#00000000" })) end
    for index = top, last do
        local node = build(index)
        if state.reveal and index == cursor then reveal = node.props.key end
        table.insert(rows, node)
    end
    if last < count then table.insert(rows, ui.box({ key = "below", height = (count - last) * step - 2, fill = "#00000000" })) end
    local height = visible * step - 2
    -- Only the box around it limits a scroll area; the negative padding takes
    -- back half of the 8 px the host leaves free on each side of it.
    return ui.column({ key = key, height = height, padding = -4 }, {
        ui.scroll({ key = "scroll", flexGrow = 1, gap = 2, revealKey = reveal, onScroll = count > built and function(offset, extent)
            local share = tonumber(offset) / math.max(1, tonumber(extent))
            local first = math.floor(share * (count * step - height) / step) + 1
            local near = first < top + 4 and top > 1 or first + visible > last - 4 and last < count
            if near then state.top, state.reveal = math.max(1, first - margin), false; controller:save() end
        end or nil }, rows),
    })
end

-- Each focus change needs a new key: the host grants focus once per node.
local function focus(state, searching)
    state.searching, state.focusRevision = searching, (state.focusRevision or 0) + 1
end

-- Enter and "/" reach a panel only through a focused field, so an unseen one
-- holds the keyboard while the list has it.
local function keyCatcher(controller, state, name, activate)
    return ui.row({ height = 1, opacity = 0, clip = true }, { ui.input({ key = name, focus = true, width = 1, height = 1, frameVisible = false,
        onChange = function(text)
            local before = state.typedIn == name and state.typed or 0
            state.typedIn, state.typed = name, #text
            local key = string.sub(text, -1)
            if #text > before then controller.press(key == " " and "space" or key) end
        end, onSubmit = activate }) })
end

-- A native button has one glyph on its left; Omarchy's selector chevron sits right.
-- An option's `info` puts an info sign beside it and explains it on hover, as
-- Omarchy does for a folder that is already here.
local function infoGlyph()
    return ui.glyph({ name = "info-circle", size = Ui.bodySmall, color = Palette.roles.warning })
end

-- The sender gives way first: two long names would run over the buttons.
local function sender(text)
    return ui.label({ text = text, color = "on_surface_variant", fontSize = Ui.caption, maxLines = 1, maxWidth = 90 })
end

function Dropdown.trigger(key, text, callback, enabled, muted, help, trailing, inert, info)
    local cells = { ui.label({ text = text, color = muted and "on_surface_variant" or "on_surface", fontSize = Ui.body, maxLines = 1, flexGrow = 1, minWidth = 0 }) }
    if info then table.insert(cells, infoGlyph()) end
    if trailing then table.insert(cells, sender(trailing)) end
    -- Omarchy dims the chevron of a selector with nothing else to choose.
    table.insert(cells, ui.glyph({ name = "chevron-down", size = Ui.bodySmall, color = inert and "on_surface/0.32" or "on_surface/0.8" }))
    return ui.row({ key = key, gap = 8, align = "center", height = Ui.control, paddingH = 10, radius = 4, border = "outline_variant",
        borderWidth = 1, fill = "on_surface/0.05", flexGrow = 1, minWidth = 0, tooltip = help, onClick = enabled ~= false and callback or nil, opacity = enabled ~= false and 1 or 0.5 }, cells)
end

function Dropdown.render(controller, owner, key, label, rows, selected, choose, options)
    options = options or {}
    owner.selectors = owner.selectors or {}
    local state = owner.selectors[key] or { open = false, query = "" }
    owner.selectors[key] = state
    local chosen
    for _, row in rows do if row.id == selected then chosen = row end end
    local function close() state.open = false; controller:save() end
    local trigger = Dropdown.trigger("select-" .. key, options.selectedLabel or (chosen and chosen.label) or "Choose", function()
        -- Omarchy's selector only opens with something to choose.
        if options.openable == false or (options.openable == nil and #rows <= 1) then return end
        state.open = not state.open
        if state.open then
            -- Omarchy clears the search with each opening.
            state.query, state.cursor, state.top, state.reveal = "", nil, nil, true
            focus(state, false)
            if options.onSearch then options.onSearch("") end
            if options.onOpen then options.onOpen() end
            owner.disclosures = {}
            for other, item in owner.selectors do if other ~= key then item.open = false end end
        end
        controller:save()
    end, true, false, not state.open and (options.help or chosen and chosen.info) or nil, chosen and chosen.trailing, options.openable == false or (options.openable == nil and #rows <= 1),
        chosen and chosen.info)
    if not state.open then return trigger end
    controller.openList = { list = "list-" .. key, trigger = "select-" .. key }
    local query = options.query or state.query
    local matches = {}
    for _, row in rows do
        if options.filtered or Model.matchesSearch(row.label, query) then table.insert(matches, row) end
    end
    local cursor = 1
    -- Omarchy returns to the first result as the search changes.
    if state.searchEdited then state.searchEdited = nil
    else for index, row in matches do if row.id == (state.cursor or selected) then cursor = index end end end
    state.cursor = matches[cursor] and matches[cursor].id
    local function activate()
        local row = matches[cursor]
        if row and row.enabled ~= false and not controller:busy() then
            state.open = false; choose(row.id); controller:save()
        end
    end
    local function search(text)
        state.query, state.cursor, state.reveal, state.searchEdited = text, nil, true, true
        if options.onSearch then options.onSearch(text) end
    end
    controller.navigation = function(chord, raw)
        if chord == "Alt+Left" then
            -- As Omarchy's Escape, which this host keeps for closing the panel.
            if not state.searching and query == "" then close(); return true end
            search(""); focus(state, false); controller:save()
            return true
        end
        if chord == "Alt+Return" then activate(); return true end
        if raw == "/" then focus(state, true); controller:save(); return true end
        if raw == "cursor-right" and options.onRight then options.onRight(); return true end
        local delta = chord == "Alt+Down" and 1 or (chord == "Alt+Up" and -1 or 0)
        if delta == 0 then return false end
        -- Omarchy's list stops at both ends.
        local nextIndex = cursor + delta
        while matches[nextIndex] and matches[nextIndex].enabled == false do nextIndex += delta end
        if matches[nextIndex] then state.cursor, state.reveal = matches[nextIndex].id, true; controller:save() end
        return true
    end
    -- An open popup owns the letters, and the list gets them back after it.
    local held = options.holdsKeys ~= nil and options.holdsKeys() == true
    if held ~= (state.held == true) then
        focus(state, not held and state.searchNext == true)
        state.held, state.searchNext = held, nil
    end
    local revision = tostring(state.focusRevision or 0)
    local field = ui.input({ key = "search-" .. key .. "-" .. revision, value = query, focus = state.searching == true, height = Ui.control, fontSize = Ui.body, flexGrow = 1,
        placeholder = state.searching and "" or "To search press '/'",
        onChange = function(text)
            -- A click into the field starts the search as well.
            state.searching = true
            search(text); controller:save()
        end, onSubmit = activate })
    local head = { ui.row({ gap = 6, align = "center" }, options.accessory and { field, options.accessory() } or { field }) }
    if not state.searching then
        table.insert(head, keyCatcher(controller, state, "keys-" .. key .. "-" .. revision, function() controller.press("Alt+Return") end))
    end
    local children = { ui.column({ gap = 0 }, head) }
    local function build(index)
        local row = matches[index]
        -- Omarchy's highlight is a band across the row, status dot included.
        local enabled = row.enabled ~= false and not controller:busy()
        local cells = { ui.label({ text = row.label, fontSize = Ui.body, maxLines = 1, flexGrow = 1, minWidth = 0 }) }
        local hover = enabled and function(hovered)
            if hovered == "true" and state.cursor ~= row.id then state.cursor, state.reveal = row.id, false; controller:save() end
        end or nil
        if row.info then table.insert(cells, infoGlyph()) end
        if row.trailing then table.insert(cells, sender(row.trailing)) end
        -- The square takes the row's hover, so it marks the row as well.
        if row.role then table.insert(cells, statusDot("dot-" .. row.id, Palette.roles[row.role], row.description, hover)) end
        return ui.row({ key = "option-" .. key .. "-" .. row.id, gap = 8, align = "center", height = Ui.control, paddingH = 10, radius = 5,
            fill = index == cursor and "on_surface/0.18" or "#00000000", opacity = enabled and 1 or 0.5,
            onClick = enabled and function() state.open = false; choose(row.id); controller:save() end or nil,
            onHover = hover, tooltip = row.info }, cells)
    end
    table.insert(children, #matches == 0 and ui.row({ paddingH = 6 }, { Caption.hint(options.empty or "No matches") })
        or Dropdown.results(controller, state, "results-" .. key, #matches, build, 8, Ui.control, cursor))
    -- A click between the rows is still in the list, and must not cost it the keyboard.
    local tree = Dropdown.surface("list-" .. key, children, { onClick = function() focus(state, state.searching == true); controller:save() end })
    -- Omarchy's list floats over the card. This host has no overlay, so a
    -- detached list takes the card's place instead.
    if options.detached then controller.dropdownList = tree; return trigger end
    return ui.column({ gap = 6 }, { trigger, tree })
end

return Dropdown
