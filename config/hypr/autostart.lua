-- Autostart (former exec-once)
hl.on("hyprland.start", function()
    -- Session plumbing for GDM logins: export the Wayland env to systemd/D-Bus services,
    -- and connect to the keyring PAM unlocked (SSH keys go through gcr-ssh-agent).
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE")
    hl.exec_cmd("gnome-keyring-daemon --start --components=secrets")
    hl.exec_cmd("/usr/lib/polkit-kde-authentication-agent-1")

    hl.exec_cmd("~/.config/matugen/wallpaper.sh --restore") -- re-apply the last wallpaper
    hl.exec_cmd("qs -c rei")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("wl-paste --watch cliphist store")
end)
