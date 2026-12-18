-- Window & layer rules (Hyprland >= 0.57 Lua).
-- User overrides go in ~/.config/rei/windowrules.lua (loaded after this by hyprland.lua).

-- --------------------------------------------------------------------------- Global defaults
hl.window_rule({ match = { class = ".*" }, suppress_event = "maximize" })
hl.window_rule({ match = { fullscreen = true }, idle_inhibit = "fullscreen" })

-- Fix empty XWayland helper/popup windows stealing focus or showing borders.
hl.window_rule({ match = { xwayland = true, class = "^$", title = "^$" }, float = true, no_focus = true })

-- --------------------------------------------------------------------------- System & utility dialogs
-- Audio, network, bluetooth, display, theming, calculators, and portals.
hl.window_rule({
    match = { class = "^(pavucontrol|pavucontrol-qt|org\\.pulseaudio\\.pavucontrol|com\\.saivert\\.pwvucontrol)$" },
    float = true,
    center = true,
    size = { 820, 560 },
})
hl.window_rule({
    match = { class = "^(nm-connection-editor|blueman-manager|overskride|nwg-displays|wdisplays)$" },
    float = true,
    center = true,
    size = { 760, 520 },
})
hl.window_rule({
    match = { class = "^(qt6ct|qt5ct|nwg-look|kvantummanager)$" },
    float = true,
    center = true,
    size = { 820, 580 },
})
hl.window_rule({
    match = { class = "^(org\\.gnome\\.Calculator|qalculate-gtk|galculator)$" },
    float = true,
    center = true,
})
hl.window_rule({
    match = { class = "^(zenity|xdg-desktop-portal-gtk|xdg-desktop-portal-kde|hyprland-share-picker)$" },
    float = true,
    center = true,
})
hl.window_rule({
    match = { class = "^(org\\.gnome\\.FileRoller|file-roller|org\\.kde\\.ark|engrampa)$" },
    float = true,
    center = true,
})

-- Screenshot annotators (snappy open, no window animation).
hl.window_rule({
    match = { class = "^(com\\.gabm\\.satty|swappy)$" },
    float = true,
    center = true,
    no_anim = true,
    opaque = true,
})

-- --------------------------------------------------------------------------- File & auth dialogs (any toolkit)
hl.window_rule({
    match = { title = "^(Open File|Open Files|Save As|Save File|Select a File|Open Folder|Select Folder|Add Folder|Choose File|Choose Files|File Upload|Export|Import|Pick a file)(.*)$" },
    float = true,
    center = true,
    size = { 920, 620 },
})
hl.window_rule({
    match = { title = "^(File Operation Progress|Confirm to replace files|Copying|Moving|Deleting)(.*)$" },
    float = true,
    center = true,
})
hl.window_rule({
    match = { title = "^(Authentication Required|Authenticate|Password Required|Enter Password|Unlock Keyring|Unlock Login Keyring)(.*)$" },
    float = true,
    center = true,
})
-- Polkit prompts are owned by the shell (PolkitModal); fallback for external agents & pinentry.
hl.window_rule({
    match = { class = "^(polkit-gnome-authentication-agent-1|org\\.gtk\\.Polkit|org\\.kde\\.polkit-kde-authentication-agent-1|gcr-prompter|pinentry.*)$" },
    float = true,
    center = true,
})

-- --------------------------------------------------------------------------- Picture-in-Picture & opaque media
-- PiP floats pinned across all workspaces, keeps aspect ratio, and stays opaque.
hl.window_rule({
    match = { title = "^(Picture-in-Picture|Picture in picture|Picture-in-picture)$" },
    float = true,
    pin = true,
    keep_aspect_ratio = true,
    opaque = true,
    size = { 640, 360 },
})
-- Keep video players, image viewers, PDF readers, and creative suites opaque (no 0.90/0.80 wash-out).
hl.window_rule({
    match = { class = "^(mpv|vlc|celluloid|io\\.github\\.celluloid_player\\.Celluloid|haruna|totem|showtime)$" },
    opaque = true,
})
hl.window_rule({
    match = { class = "^(imv|swayimg|loupe|org\\.gnome\\.Loupe|gwenview|feh|ristretto|eog|nomacs)$" },
    opaque = true,
})
hl.window_rule({
    match = { class = "^(org\\.pwmt\\.zathura|evince|org\\.gnome\\.Papers|okular)$" },
    opaque = true,
})
hl.window_rule({
    match = { class = "^(obs|com\\.obsproject\\.Studio|gimp.*|krita|inkscape|blender|kdenlive|audacity)$" },
    opaque = true,
})

-- --------------------------------------------------------------------------- Screen share & chat
-- xwaylandvideobridge (Discord/OBS screen share on Wayland) must stay invisible and never steal focus.
hl.window_rule({
    match = { class = "^(xwaylandvideobridge)$" },
    float = true,
    no_focus = true,
    no_blur = true,
    size = { 1, 1 },
})
hl.window_rule({
    match = { class = "^(org\\.telegram\\.desktop|telegramdesktop|io\\.github\\.kukuruzka165\\.materialgram)$", title = "^(Media viewer)$" },
    float = true,
    center = true,
    opaque = true,
})
hl.window_rule({
    match = { class = "^(localsend|org\\.localsend\\.localsend_app)$" },
    float = true,
    center = true,
    size = { 660, 520 },
})
hl.window_rule({
    match = { class = "^(org\\.kde\\.kdeconnect\\..*)$" },
    float = true,
    center = true,
    size = { 860, 580 },
})
hl.window_rule({
    match = { class = "^(timeshift-gtk|Timeshift-gtk)$" },
    float = true,
    center = true,
    size = { 840, 580 },
})
hl.window_rule({
    match = { class = "^(uad-ng)$" },
    float = true,
    center = true,
    size = { 960, 640 },
})
hl.window_rule({
    match = { class = "^(scrcpy)$" },
    float = true,
    center = true,
    keep_aspect_ratio = true,
    opaque = true,
})
hl.window_rule({
    match = { class = "^(zen|zen-browser|brave-origin-nightly|helium-browser|org\\.upscayl\\.Upscayl|jadx-gui|burp-StartBurp|bitchord-desktop|VirtualBox Manager|org\\.remmina\\.Remmina)$" },
    opaque = true,
})

-- --------------------------------------------------------------------------- Gaming (Steam, Proton, Gamescope, Launchers)
hl.window_rule({ match = { class = "^(steam)$" }, workspace = "5" })
hl.window_rule({
    match = { class = "^(steam)$", title = "^(Friends List|Steam - News|Steam - Notification|Sign in to Steam|Steam Settings|Properties.*)$" },
    float = true,
    center = true,
})
hl.window_rule({ match = { class = "^(gamescope)$" }, fullscreen = true, opaque = true })
hl.window_rule({ match = { class = "^(steam_app_.*|lutris|heroic|com\\.usebottles\\.bottles|PrismLauncher|retroarch|cs2|dota2)$" }, opaque = true })
hl.window_rule({ match = { class = "^(steam_app_.*)$" }, fullscreen = true })

-- --------------------------------------------------------------------------- Layer rules
-- Shell popups/toasts slide in from the right; panels keep look.lua's popin; no layer blur.
hl.layer_rule({ match = { namespace = "^rei-(notifications|screenshot)$" }, animation = "slide right" })
-- Instant screenshot region selection (slurp/hyprshot) and color picker.
hl.layer_rule({ match = { namespace = "^(selection|hyprpicker)$" }, no_anim = true })
