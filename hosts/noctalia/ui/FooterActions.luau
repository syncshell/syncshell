local Ui = require("./UiConstants.luau")
local TextButton = require("./SharedWidgetTextButton.luau")
local IconButton = require("./SharedWidgetIconButton.luau")
local BusyIcon = require("./SharedWidgetBusyIcon.luau")
local Palette = require("../controllers/ThemePaletteController.luau")
local Apps = require("../controllers/AppController.luau")
local FooterActions = {}

-- Omarchy's busy footer button turns warning-colored around an animated icon.
local function busy(key, text, icon, help)
    local node = TextButton.tinted(key, text, icon, Palette.roles.warning, nil, true, help, Ui.control)
    -- The longer busy label needs the room a native button would not take.
    node.props.flexGrow, node.props.justify, node.props.paddingH = 1, "center", 4
    return node
end

local function action(key, text, glyph, callback, enabled, help, grow)
    return ui.button({ key = key, text = text, glyph = glyph, height = Ui.control, fontSize = Ui.body, glyphSize = glyph and Ui.body or nil,
        variant = "outline", enabled = enabled ~= false, tooltip = help, flexGrow = grow, onClick = callback })
end

function FooterActions.render(controller, enabled)
    -- Dim without its program, but still there for a click or its key, which
    -- then say what is missing.
    local function app(name, key)
        local files = controller.appFiles
        return TextButton.keyed(name, key, "UI", function() controller:startApp(name) end, true,
            not Apps.found(controller.host, files, name), Apps.help(controller.host, files, name))
    end
    -- Opening on the left, acting on the right.
    return ui.row({ key = "footer-actions", gap = 6 }, {
        TextButton.keyed("webui", "[w]", "ebUI", function() controller:openWebUi() end,
            (controller.snapshot.connection or {}).online == true),
        app("tui", "[T]"),
        app("gui", "[G]"),
        controller:rescanAllShown()
            and busy(controller:actionKey("rescan-all"), "Rescanning...", BusyIcon.spin(controller, "rescan", Palette.roles.warning, "rotate-clockwise"),
                "Rescan all folders for local changes.")
            or action(controller:actionKey("rescan-all"), "Rescan all folders", "rotate-clockwise",
                function() controller:rescanAll() end, controller:canRescan(),
                "Rescan all folders for local changes.", 1),
        IconButton.render("Settings", "settings-filled", function() controller:openForm("settings") end,
            true, nil, "Settings"),
    })
end

return FooterActions
