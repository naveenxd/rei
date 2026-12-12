-- rei — Hyprland entry point (Hyprland >= 0.57 reads Lua config only).
-- Each concern lives in its own module next to this file.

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
