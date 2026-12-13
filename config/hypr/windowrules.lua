-- Window rules. Yours go in ~/.config/rei/windowrules.lua (loaded after these by hyprland.lua).

-- Small utility windows and dialogs float, centered: volume mixer, password prompt, zenity, and the
-- portal's file chooser (used by browsers and Flatpak apps).
hl.window_rule({
    match = { class = "^(pavucontrol|pavucontrol-qt|org.pulseaudio.pavucontrol|zenity|xdg-desktop-portal-gtk)$" },
    float = true,
    center = true,
})
-- File dialogs of apps that draw their own (GTK, Qt, Electron).
hl.window_rule({ match = { title = "^(Open File|Open Files|Save As|Save File|Select a File|Open Folder|Choose Files?)(.*)$" }, float = true, center = true })
-- Screenshot editors (the screenshot toast's Annotate) and other small tools.
hl.window_rule({
    match = { class = "^(com.gabm.satty|swappy|nm-connection-editor|org.gnome.Calculator|qt6ct|nwg-look)$" },
    float = true,
    center = true,
})
-- Picture-in-Picture video: floats above everything, on every workspace.
hl.window_rule({ match = { title = "^(Picture-in-Picture|Picture in picture)$" }, float = true, pin = true })
hl.window_rule({ match = { class = ".*" }, suppress_event = "maximize" })


-- Shell layers: popups and toasts slide in from the screen edge they sit on; the rest (panels,
-- menus) keep look.lua's popin. No layer blur: shell surfaces are opaque.
hl.layer_rule({ match = { namespace = "^rei-(notifications|screenshot)$" }, animation = "slide right" })
