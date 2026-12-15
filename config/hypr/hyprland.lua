-- rei — Hyprland entry point (Hyprland >= 0.57 reads Lua config only).
-- Each concern lives in its own module next to this file. These are the defaults: your own changes
-- go in ~/.config/rei/ (like end-4's custom/), so updating rei never overwrites them:
--   settings.lua   options set in rei Settings      keybinds.lua   rebinds from Settings
--   apps.lua       default apps                     windowrules.lua  your window rules
--   autostart.lua  your startup apps                hyprland.lua   your own Lua, loaded last

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

-- Qt apps take colors and icons from qt6ct (palette from matugen, see look.sh); the shell unsets it.
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")

-- Input and touchpad, ported from end-4.
hl.config({
    input = {
        kb_layout = "us",
        numlock_by_default = true,
        repeat_delay = 250,
        repeat_rate = 35,
        follow_mouse = 1,
        off_window_axis_events = 2,
        touchpad = {
            natural_scroll = true,
            disable_while_typing = true,
            clickfinger_behavior = true,
            scroll_factor = 0.7,
        },
    },
    gestures = {
        workspace_swipe_distance = 700,
        workspace_swipe_cancel_ratio = 0.2,
        workspace_swipe_min_speed_to_force = 5,
        workspace_swipe_direction_lock = true,
        workspace_swipe_direction_lock_threshold = 10,
        workspace_swipe_create_new = true,
    },
})

-- Touchpad gestures, ported from end-4 (its 4-finger up/down opened the ii overview, which rei
-- does not have; here they open the Control Center).
hl.gesture({ fingers = 3, direction = "swipe", action = "move" })
hl.gesture({ fingers = 3, direction = "pinch", action = "fullscreen" })
hl.gesture({ fingers = 4, direction = "horizontal", action = "workspace" })
hl.gesture({ fingers = 4, direction = "up", action = function()
    hl.dispatch(hl.dsp.exec_cmd("qs -c rei ipc call control toggle"))
end })
hl.gesture({ fingers = 4, direction = "down", action = function()
    hl.dispatch(hl.dsp.exec_cmd("qs -c rei ipc call control toggle"))
end })

require("look")
require("keybinds")
require("windowrules")
require("autostart")

-- Per-user overrides (see the top of this file).
local user = os.getenv("HOME") .. "/.config/rei/"
local okSettings, settings = pcall(dofile, user .. "settings.lua")
if okSettings and type(settings) == "table" then
    -- { ["general.gaps_in"] = 5 } -> hl.config({ general = { gaps_in = 5 } })
    -- { ["monitor.eDP-1"] = 1.25 } or { ["monitor.eDP-1.mode"] = "1920x1080@144.00" } -> hl.monitor(...)
    local tree, monitors = {}, {}
    local function mon(name)
        monitors[name] = monitors[name] or { output = name, mode = "preferred", position = "auto", scale = 1 }
        return monitors[name]
    end
    for path, value in pairs(settings) do
        local output, field = tostring(path):match("^monitor%.([^.]+)%.([^.]+)$")
        if output and (field == "scale" or field == "mode" or field == "position") then
            mon(output)[field] = value
            goto continue
        end
        output = tostring(path):match("^monitor%.([^.]+)$")
        if output then
            mon(output).scale = value
            goto continue
        end
        local node, parts = tree, {}
        for part in tostring(path):gmatch("[^.]+") do parts[#parts + 1] = part end
        for i = 1, #parts - 1 do
            node[parts[i]] = node[parts[i]] or {}
            node = node[parts[i]]
        end
        node[parts[#parts]] = value
        ::continue::
    end
    pcall(hl.config, tree)
    for _, m in pairs(monitors) do pcall(hl.monitor, m) end
end
-- Optional user files, in this order (hyprland.lua last, so it can change anything). Errors show in
-- Hyprland's error bar.
for _, name in ipairs({ "windowrules.lua", "autostart.lua", "hyprland.lua" }) do
    local f = io.open(user .. name, "r")
    if f then
        f:close()
        dofile(user .. name)
    end
end
