-- Autostart (former exec-once)
hl.on("hyprland.start", function()
    hl.exec_cmd("~/.config/matugen/wallpaper.sh --restore") -- re-apply the last wallpaper
    hl.exec_cmd("qs -c rei")
    hl.exec_cmd("wl-paste --watch cliphist store")
    hl.exec_cmd("/usr/lib/polkit-kde-authentication-agent-1")
end)
