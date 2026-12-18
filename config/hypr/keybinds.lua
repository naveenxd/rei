-- Keybindings, ported from end-4 (dots-hyprland). Shell-specific end-4 binds map to rei IPC.
-- Every bind has a `--| KEYS | Category: Description` line above it: it feeds the
-- Settings > Keybindings cheat sheet.
-- Rebinds from Settings live in ~/.config/rei/keybinds.lua ({ ["DEFAULT KEYS"] = "NEW KEYS" }):
-- hl.bind is wrapped while this file runs, so the lines below stay the defaults.
local okRebinds, rebinds = pcall(dofile, os.getenv("HOME") .. "/.config/rei/keybinds.lua")
if not okRebinds or type(rebinds) ~= "table" then rebinds = {} end
local rawBind = hl.bind
hl.bind = function(keys, ...) return rawBind(rebinds[keys] or keys, ...) end

local qs = "qs -c rei ipc call "
local qsDir = "~/.config/quickshell/rei"
-- Default apps. Settings › Apps & Terminal writes per-user choices to ~/.config/rei/apps.lua
-- (a Lua file returning a table with the same keys), which override these.
local apps = {
    terminal = "kitty",
    fileManager = "nemo",
    tuiFileManager = "yazi", -- runs inside the terminal
    browser = "zen-browser",
    codeEditor = "antigravity",
    textEditor = "gnome-text-editor",
    volumeMixer = "pavucontrol-qt",
    taskManager = "kitty btop",
}
local okApps, userApps = pcall(dofile, os.getenv("HOME") .. "/.config/rei/apps.lua")
if okApps and type(userApps) == "table" then
    for k, v in pairs(userApps) do
        if apps[k] ~= nil and type(v) == "string" then apps[k] = v end
    end
end
-- The browser and code editor defaults are optional apps: when one is not installed, use the first
-- installed browser (else the system default) and the text editor, so a fresh install works.
-- Searches PATH, no process.
local function installed(cmd)
    local bin = cmd:match("^%S+")
    local paths = bin:find("/") and { bin } or {}
    for dir in (os.getenv("PATH") or "/usr/bin"):gmatch("[^:]+") do paths[#paths + 1] = dir .. "/" .. bin end
    for _, p in ipairs(paths) do
        local f = io.open(p)
        if f then f:close(); return true end
    end
    return false
end
if not installed(apps.browser) then
    apps.browser = "sh -c 'gtk-launch \"$(xdg-settings get default-web-browser)\" || xdg-open https://archlinux.org'"
    for _, b in ipairs({ "zen-browser", "firefox", "brave", "chromium", "librewolf" }) do
        if installed(b) then apps.browser = b; break end
    end
end
if not installed(apps.codeEditor) then
    apps.codeEditor = installed(apps.textEditor) and apps.textEditor or apps.terminal .. " -e " .. (os.getenv("EDITOR") or "nano")
end
local terminal, fileManager, tuiFileManager = apps.terminal, apps.fileManager, apps.tuiFileManager
local termSpawn = terminal == "kitty" and "kitty -1" or terminal
local browser, codeEditor, textEditor = apps.browser, apps.codeEditor, apps.textEditor
local volumeMixer, taskManager = apps.volumeMixer, apps.taskManager

------------------------------------------------------------------ Shell
--| SUPER (tap) | Shell: App launcher
hl.bind("SUPER + SUPER_L", hl.dsp.exec_cmd(qs .. "launcher apps"), { release = true })
hl.bind("SUPER + SUPER_R", hl.dsp.exec_cmd(qs .. "launcher apps"), { release = true })
--| SUPER + Space | Shell: App launcher
hl.bind("SUPER + Space", hl.dsp.exec_cmd(qs .. "launcher apps"))
--| SUPER + A | Shell: Control Center
hl.bind("SUPER + A", hl.dsp.exec_cmd(qs .. "control toggle"))
--| SUPER + N | Shell: Control Center
hl.bind("SUPER + N", hl.dsp.exec_cmd(qs .. "control toggle"))
--| SUPER + I | Shell: Settings
hl.bind("SUPER + I", hl.dsp.exec_cmd(qs .. "settings toggle"))
--| SUPER + , | Shell: Settings
hl.bind("SUPER + comma", hl.dsp.exec_cmd(qs .. "settings toggle"))
--| SUPER + / | Shell: Keybinding cheat sheet
hl.bind("SUPER + Slash", hl.dsp.exec_cmd(qs .. "keybinds toggle"))
--| CTRL + SUPER + T | Shell: Change wallpaper
hl.bind("CTRL + SUPER + T", hl.dsp.exec_cmd(qs .. "settings wallpapers"))
--| CTRL + SUPER + R | Shell: Reload Hyprland & rei shell
hl.bind("CTRL + SUPER + R", hl.dsp.exec_cmd("sh -c 'hyprctl reload >/dev/null; exec " .. qsDir .. "/scripts/shell.sh --restart'"))
--| CTRL + ALT + Delete | Shell: Session menu
hl.bind("CTRL + ALT + Delete", hl.dsp.exec_cmd(qs .. "session toggle"))
--| CTRL + SHIFT + ALT + Delete | Shell: Exit Hyprland
hl.bind("CTRL + SHIFT + ALT + Delete", hl.dsp.exit())

------------------------------------------------------------------ Utilities
--| SUPER + V | Utilities: Clipboard history
hl.bind("SUPER + V", hl.dsp.exec_cmd(qs .. "launcher clipboard"))
--| SUPER + . | Utilities: Emoji picker
hl.bind("SUPER + Period", hl.dsp.exec_cmd(qs .. "launcher emoji"))
--| SUPER + SHIFT + S | Utilities: Screen snip >> ~/Pictures/Screenshots & clipboard
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd(qsDir .. "/scripts/screenshot.sh region"))
--| SUPER + SHIFT + X | Utilities: Text recognition (OCR) >> clipboard
hl.bind("SUPER + SHIFT + X", hl.dsp.exec_cmd(
    -- One selection at a time (this user's); cancelling slurp stops here. Private temp file, removed on exit.
    [[pgrep -u "$USER" -x slurp >/dev/null && exit
    command -v tesseract >/dev/null || { notify-send -a OCR "Text recognition needs tesseract" "sudo pacman -S tesseract tesseract-data-eng"; exit 1; }
    geo="$(slurp)" || exit 0
    f="$(mktemp /tmp/rei-ocr-XXXXXX.png)" && trap 'rm -f "$f"' EXIT
    grim -g "$geo" "$f" && tesseract "$f" stdout -l "$(tesseract --list-langs | awk 'NR>1{print $1}' | paste -sd+)" | wl-copy]]))
--| SUPER + SHIFT + R | Utilities: Record region (again to stop)
hl.bind("SUPER + SHIFT + R", hl.dsp.exec_cmd(qsDir .. "/scripts/record.sh toggle-region"))
--| SUPER + ALT + R | Utilities: Record screen (again to stop)
hl.bind("SUPER + ALT + R", hl.dsp.exec_cmd(qsDir .. "/scripts/record.sh toggle-full"))
--| SUPER + SHIFT + C | Utilities: Pick color >> clipboard
hl.bind("SUPER + SHIFT + C", hl.dsp.exec_cmd("hyprpicker -a"))
--| Print | Utilities: Screenshot >> ~/Pictures/Screenshots & clipboard
hl.bind("Print", hl.dsp.exec_cmd(qsDir .. "/scripts/screenshot.sh screen"), { locked = true })

------------------------------------------------------------------ Screen
local function zoom(delta)
    local z = hl.get_config("cursor:zoom_factor") + delta
    hl.config({ cursor = { zoom_factor = math.max(1.0, math.min(3.0, z)) } })
end
--| SUPER + - | Screen: Zoom out
hl.bind("SUPER + Minus", function() zoom(-0.3) end, { repeating = true })
hl.bind("SUPER + code:82", function() zoom(-0.3) end, { repeating = true })
--| SUPER + = | Screen: Zoom in
hl.bind("SUPER + Equal", function() zoom(0.3) end, { repeating = true })
hl.bind("SUPER + code:86", function() zoom(0.3) end, { repeating = true })
--| Brightness keys | Screen: Brightness up / down
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl s 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("sh -c 'm=$(brightnessctl m); brightnessctl -n $((m > 100 ? m / 100 : 1)) s 5%-'"), { locked = true, repeating = true })

------------------------------------------------------------------ Media
--| Volume keys | Media: Volume up / down (2%, up to 150%)
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 2%+ -l 1.5"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 2%-"), { locked = true, repeating = true })
--| SUPER + SHIFT + N | Media: Next track
hl.bind("SUPER + SHIFT + N", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("SUPER + SHIFT + ALT + mouse:276", hl.dsp.exec_cmd("playerctl next"))
--| SUPER + SHIFT + B | Media: Previous track
hl.bind("SUPER + SHIFT + B", hl.dsp.exec_cmd("playerctl previous"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })
hl.bind("SUPER + SHIFT + ALT + mouse:275", hl.dsp.exec_cmd("playerctl previous"))
--| SUPER + SHIFT + P | Media: Play / pause
hl.bind("SUPER + SHIFT + P", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
--| SUPER + SHIFT + M | Media: Toggle mute
hl.bind("SUPER + SHIFT + M", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_SINK@ toggle"), { locked = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_SINK@ toggle"), { locked = true })
--| SUPER + ALT + M | Media: Toggle mic
hl.bind("SUPER + ALT + M", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_SOURCE@ toggle"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_SOURCE@ toggle"), { locked = true })
hl.bind("ALT + XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_SOURCE@ toggle"), { locked = true })
local capsCmd = [[sh -c 'for l in /sys/class/leds/*::capslock/brightness; do [ -r "$l" ] && { [ "$(cat "$l")" -gt 0 ] && s=true || s=false; qs -c rei ipc call -- osd caps "$s"; break; }; done']]
hl.bind("Caps_Lock", hl.dsp.exec_cmd(capsCmd), { non_consuming = true, locked = true, release = true })
hl.bind("CAPS + Caps_Lock", hl.dsp.exec_cmd(capsCmd), { non_consuming = true, locked = true, release = true })

------------------------------------------------------------------ Window
--| SUPER + LMB / MMB drag | Window: Move
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:274", hl.dsp.window.drag(), { mouse = true })
--| SUPER + RMB drag | Window: Resize
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })
--| SUPER + Arrows / [ ] | Window: Focus in direction
--| SUPER + SHIFT + Arrows | Window: Move in direction
for _, d in ipairs({ { "Left", "l" }, { "Right", "r" }, { "Up", "u" }, { "Down", "d" } }) do
    hl.bind("SUPER + " .. d[1], hl.dsp.focus({ direction = d[2] }))
    hl.bind("SUPER + SHIFT + " .. d[1], hl.dsp.window.move({ direction = d[2] }))
end
--| SUPER + ALT + Arrows | Window: Resize (hold to repeat)
for _, d in ipairs({ { "Left", -40, 0 }, { "Right", 40, 0 }, { "Up", 0, -40 }, { "Down", 0, 40 } }) do
    hl.bind("SUPER + ALT + " .. d[1], hl.dsp.window.resize({ x = d[2], y = d[3], relative = true }), { repeating = true })
end
hl.bind("SUPER + BracketLeft", hl.dsp.focus({ direction = "l" }))
hl.bind("SUPER + BracketRight", hl.dsp.focus({ direction = "r" }))
--| ALT + Tab | Window: Switch windows across workspaces (hold Alt, Tab again for next)
hl.bind("ALT + Tab", hl.dsp.global("quickshell:switcherNext"))
--| ALT + SHIFT + Tab | Window: Switch windows, backwards
hl.bind("ALT + SHIFT + Tab", hl.dsp.global("quickshell:switcherPrev"))
-- Alt held: its press and release reach the shell as one global shortcut; releasing Alt picks the
-- window (same as end-4's Super+Tab). Transparent: apps still get Alt.
for _, alt in ipairs({ "ALT_L", "ALT_R" }) do
    hl.bind(alt, hl.dsp.global("quickshell:altHeld"), { ignore_mods = true, transparent = true })
    hl.bind(alt, hl.dsp.global("quickshell:altHeld"), { ignore_mods = true, transparent = true, release = true })
end
--| SUPER + Q | Window: Close
hl.bind("SUPER + Q", hl.dsp.window.close())
hl.bind("ALT + F4", function()
    hl.exec_cmd("notify-send \"Wrong close keybind\" \"Super+Q to close. Use Alt+F4 for Windows VMs\" -a Hyprland")
end, { non_consuming = true })
--| SUPER + SHIFT + ALT + Q | Window: Force kill (click a window)
hl.bind("SUPER + SHIFT + ALT + Q", hl.dsp.exec_cmd("hyprctl kill"))
--| SUPER + ; / ' | Window: Adjust split ratio
hl.bind("SUPER + Semicolon", hl.dsp.layout("splitratio -0.1"), { repeating = true })
hl.bind("SUPER + Apostrophe", hl.dsp.layout("splitratio +0.1"), { repeating = true })
--| SUPER + ALT + Space | Window: Float / tile
hl.bind("SUPER + ALT + Space", hl.dsp.window.float({ action = "toggle" }))
--| SUPER + D | Window: Maximize
hl.bind("SUPER + D", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
--| SUPER + F | Window: Fullscreen
hl.bind("SUPER + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
--| SUPER + ALT + F | Window: Fullscreen spoof
hl.bind("SUPER + ALT + F", hl.dsp.window.fullscreen_state({ internal = 0, client = 3, action = "toggle" }))
--| SUPER + P | Window: Pin
hl.bind("SUPER + P", hl.dsp.window.pin())
--| CTRL + SUPER + \ | Window: Resize to 640x480
hl.bind("CTRL + SUPER + Backslash", hl.dsp.window.resize({ x = 640, y = 480, "exact" }))
--| SUPER + ALT + 1..0 | Window: Send to workspace (stay)
--| SUPER + SHIFT + 1..0 | Window: Move to workspace (follow)
local numpad = { 87, 88, 89, 83, 84, 85, 79, 80, 81, 90 }
for i = 1, 10 do
    hl.bind("SUPER + ALT + " .. (i % 10), hl.dsp.window.move({ workspace = i, follow = false }))
    hl.bind("SUPER + ALT + code:" .. numpad[i], hl.dsp.window.move({ workspace = i, follow = false }))
    hl.bind("SUPER + SHIFT + " .. (i % 10), hl.dsp.window.move({ workspace = i }))
end
--| SUPER + SHIFT + Scroll / PgUp / PgDn | Window: Send to workspace left / right
for _, k in ipairs({ { "SUPER + SHIFT + mouse_up", "r-1" }, { "SUPER + SHIFT + mouse_down", "r+1" },
                     { "SUPER + ALT + mouse_up", "r-1" }, { "SUPER + ALT + mouse_down", "r+1" },
                     { "SUPER + SHIFT + Page_Up", "r-1" }, { "SUPER + SHIFT + Page_Down", "r+1" },
                     { "SUPER + ALT + Page_Up", "r-1" }, { "SUPER + ALT + Page_Down", "r+1" },
                     { "CTRL + SUPER + SHIFT + Left", "r-1" }, { "CTRL + SUPER + SHIFT + Right", "r+1" } }) do
    hl.bind(k[1], hl.dsp.window.move({ workspace = k[2] }))
end
--| SUPER + ALT + S | Window: Send to scratchpad
hl.bind("SUPER + ALT + S", hl.dsp.window.move({ workspace = "special:special", follow = false }))

------------------------------------------------------------------ Workspace
--| SUPER + 1..0 | Workspace: Focus
for i = 1, 10 do
    hl.bind("SUPER + " .. (i % 10), hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + code:" .. (9 + i), hl.dsp.focus({ workspace = i })) -- raw keycodes for non-US layouts
    hl.bind("SUPER + code:" .. numpad[i], hl.dsp.focus({ workspace = i }))
end
--| CTRL + SUPER + Left / Right | Workspace: Focus left / right
--| SUPER + Scroll / PgUp / PgDn | Workspace: Focus left / right
for _, k in ipairs({ { "CTRL + SUPER + Left", "r-1" }, { "CTRL + SUPER + Right", "r+1" },
                     { "CTRL + SUPER + ALT + Left", "m-1" }, { "CTRL + SUPER + ALT + Right", "m+1" },
                     { "SUPER + Page_Up", "r-1" }, { "SUPER + Page_Down", "r+1" },
                     { "CTRL + SUPER + Page_Up", "r-1" }, { "CTRL + SUPER + Page_Down", "r+1" },
                     { "SUPER + mouse_up", "-1" }, { "SUPER + mouse_down", "+1" },
                     { "CTRL + SUPER + mouse_up", "r-1" }, { "CTRL + SUPER + mouse_down", "r+1" },
                     { "CTRL + SUPER + BracketLeft", "-1" }, { "CTRL + SUPER + BracketRight", "+1" },
                     { "CTRL + SUPER + Up", "r-5" }, { "CTRL + SUPER + Down", "r+5" } }) do
    hl.bind(k[1], hl.dsp.focus({ workspace = k[2] }))
end
--| SUPER + S | Workspace: Toggle scratchpad
hl.bind("SUPER + S", hl.dsp.workspace.toggle_special("special"))
hl.bind("CTRL + SUPER + S", hl.dsp.workspace.toggle_special("special"))
hl.bind("SUPER + mouse:275", hl.dsp.workspace.toggle_special("special"))

------------------------------------------------------------------ Virtual machines
--| SUPER + ALT + F1 | Session: Toggle VM passthrough (disables all binds)
hl.define_submap("virtual-machine", function()
    hl.bind("SUPER + ALT + F1", function()
        local current = hl.get_current_submap()
        if current == "virtual-machine" then
            hl.dispatch(hl.dsp.exec_cmd("notify-send 'Exited Virtual Machine submap' 'Keybinds re-enabled' -a 'Hyprland'"))
            hl.dispatch(hl.dsp.submap("reset"))
        elseif current == "" then
            hl.dispatch(hl.dsp.exec_cmd("notify-send 'Entered Virtual Machine submap' 'Keybinds disabled. hit SUPER+ALT+F1 to escape' -a 'Hyprland'"))
            hl.dispatch(hl.dsp.submap("virtual-machine"))
        end
    end, { submap_universal = true })
end)

------------------------------------------------------------------ Session
--| SUPER + L | Session: Lock
hl.bind("SUPER + L", hl.dsp.exec_cmd("loginctl lock-session"))
--| SUPER + SHIFT + L | Session: Sleep
hl.bind("SUPER + SHIFT + L", hl.dsp.exec_cmd("systemctl suspend || loginctl suspend"), { locked = true })
--| CTRL + SHIFT + ALT + SUPER + Delete | Session: Shut down
hl.bind("CTRL + SHIFT + ALT + SUPER + Delete", hl.dsp.exec_cmd("systemctl poweroff || loginctl poweroff"))

------------------------------------------------------------------ Apps
--| SUPER + Return / T, CTRL + ALT + T | App: Terminal
hl.bind("SUPER + Return", hl.dsp.exec_cmd(termSpawn))
hl.bind("SUPER + T", hl.dsp.exec_cmd(terminal))
hl.bind("CTRL + ALT + T", hl.dsp.exec_cmd(terminal))
--| SUPER + E | App: File manager
hl.bind("SUPER + E", hl.dsp.exec_cmd(fileManager))
--| SUPER + SHIFT + E | App: Terminal file manager
hl.bind("SUPER + SHIFT + E", hl.dsp.exec_cmd(terminal .. " -e " .. tuiFileManager))
--| SUPER + W / B | App: Browser
hl.bind("SUPER + W", hl.dsp.exec_cmd(browser))
hl.bind("SUPER + B", hl.dsp.exec_cmd(browser))
--| SUPER + C | App: Code editor
hl.bind("SUPER + C", hl.dsp.exec_cmd(codeEditor))
--| SUPER + X | App: Text editor
hl.bind("SUPER + X", hl.dsp.exec_cmd(textEditor))
--| CTRL + SUPER + V | App: Volume mixer
hl.bind("CTRL + SUPER + V", hl.dsp.exec_cmd(volumeMixer))
--| CTRL + SHIFT + Escape | App: Task manager
hl.bind("CTRL + SHIFT + Escape", hl.dsp.exec_cmd(taskManager))

-- Settings > Keybindings records new shortcuts in this submap: it has no other binds, so key
-- combos reach the shell instead of running. SUPER + Escape leaves it if the shell is gone.
hl.define_submap("rei-record", function()
    hl.bind("SUPER + Escape", hl.dsp.submap("reset"))
end)

hl.bind = rawBind -- end of the rebind wrapper (see the top)
