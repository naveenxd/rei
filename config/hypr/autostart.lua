-- Autostart (former exec-once)
hl.on("hyprland.start", function()
    -- Session plumbing: export the Wayland env to systemd/D-Bus services, and connect to the
    -- keyring PAM unlocked (SSH keys go through gcr-ssh-agent). Password prompts (polkit) come from
    -- the rei shell itself.
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE")
    hl.exec_cmd("gnome-keyring-daemon --start --components=secrets")

    hl.exec_cmd("~/.config/matugen/wallpaper.sh --restore") -- re-apply the last wallpaper
    -- Apply cursor, icons and GTK/Qt light/dark first: the shell's icon theme depends on them.
    hl.exec_cmd("sh -c '~/.config/quickshell/rei/scripts/look.sh apply; exec ~/.config/quickshell/rei/scripts/shell.sh'")
    -- hypridle.conf sources the per-user overrides: make sure the file exists.
    hl.exec_cmd("sh -c 'mkdir -p ~/.config/rei && touch ~/.config/rei/hypridle.conf && exec hypridle'")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("sh -c 'command -v kdeconnect-indicator >/dev/null && exec kdeconnect-indicator; command -v kdeconnectd >/dev/null && exec kdeconnectd'")
end)
