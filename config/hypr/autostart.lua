-- Autostart (former exec-once)
hl.on("hyprland.start", function()
    -- Session plumbing for GDM logins: export the Wayland env to systemd/D-Bus services,
    -- and connect to the keyring PAM unlocked (SSH keys go through gcr-ssh-agent).
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE")
    hl.exec_cmd("gnome-keyring-daemon --start --components=secrets")
    hl.exec_cmd("/usr/lib/polkit-kde-authentication-agent-1")

    hl.exec_cmd("~/.config/matugen/wallpaper.sh --restore") -- re-apply the last wallpaper
    -- Apply cursor, icons and GTK/Qt light/dark first: the shell's icon theme depends on them.
    hl.exec_cmd("sh -c '~/.config/quickshell/rei/scripts/look.sh apply; exec ~/.config/quickshell/rei/scripts/shell.sh'")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("wl-paste --watch cliphist store")
end)
