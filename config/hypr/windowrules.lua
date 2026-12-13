-- Window rules. Yours go in ~/.config/rei/windowrules.lua (loaded after these by hyprland.lua).

-- Small utility windows and dialogs float, centered: volume mixer, password prompt, zenity, and the
-- portal's file chooser (used by browsers and Flatpak apps).
hl.window_rule({
    match = { class = "^(pavucontrol|pavucontrol-qt|org.pulseaudio.pavucontrol|org.kde.polkit-kde-authentication-agent-1|zenity|xdg-desktop-portal-gtk)$" },
    float = true,
    center = true,
})
-- File dialogs of apps that draw their own (GTK, Qt, Electron).
hl.window_rule({ match = { title = "^(Open File|Open Files|Save As|Save File|Select a File|Open Folder|Choose Files?)(.*)$" }, float = true, center = true })
-- Picture-in-Picture video: floats above everything, on every workspace.
hl.window_rule({ match = { title = "^(Picture-in-Picture|Picture in picture)$" }, float = true, pin = true })
hl.window_rule({ match = { class = ".*" }, suppress_event = "maximize" })

