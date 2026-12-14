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

-- Steam: main window on workspace 5; its small dialogs and chat float.
hl.window_rule({ match = { class = "^(steam)$" }, workspace = "5" })
hl.window_rule({ match = { title = "^(Friends List|Steam - Notification|Sign in to Steam)$" }, float = true, center = true })
-- Gamescope (Steam Play / Proton): full screen, no focus stealing by other windows mattering.
hl.window_rule({ match = { class = "^(gamescope)$" }, fullscreen = true })
-- OBS is a normal tiled app, but its dialogs float (already covered generically by the titles above).
-- xwaylandvideobridge (required by Discord/OBS screen share on Wayland) must never steal focus.
hl.window_rule({ match = { class = "^(xwaylandvideobridge)$" }, float = true, no_focus = true })
-- Password and authentication prompts from other toolkits.
hl.window_rule({ match = { title = "^(Authentication Required|Authenticate|Password Required|Enter Password)$" }, float = true, center = true })
-- Polkit prompts are owned by the shell (PolkitModal); this covers the system fallback dialog.
hl.window_rule({ match = { class = "^(polkit-gnome-authentication-agent-1|org.gtk.Polkit)$" }, float = true, center = true })


-- Shell layers: popups and toasts slide in from the screen edge they sit on; the rest (panels,
-- menus) keep look.lua's popin. No layer blur: shell surfaces are opaque.
hl.layer_rule({ match = { namespace = "^rei-(notifications|screenshot)$" }, animation = "slide right" })
