-- Crisp look: subtle window blur (Hyprland only, see CLAUDE.md), no shadows.
hl.config({
    general = {
        -- Spacing, strokes and rounding match end-4 as it runs live.
        gaps_in = 2,
        gaps_out = 5,
        gaps_workspaces = 50,
        border_size = 1,
        resize_on_border = true,
        col = {
            active_border = "rgba(ffffff55)",
            inactive_border = "rgba(31313633)",
        },
        layout = "dwindle",
    },

    decoration = {
        rounding = 18,
        rounding_power = 2.5,
        -- Translucency is what makes blur visible; values from end-4.
        active_opacity = 0.90,
        inactive_opacity = 0.80,
        dim_inactive = true,
        dim_strength = 0.08,
        dim_special = 0.25,
        -- Values from end-4 (custom/general.lua) as it runs live.
        blur = {
            enabled = true,
            size = 6,
            passes = 3,
            ignore_opacity = true,
            new_optimizations = true,
            xray = false,
            special = false,
            noise = 0.05,
            vibrancy = 0.16,
            brightness = 1.0,
            contrast = 1.0,
            popups = true,
        },
        shadow = { enabled = false },
    },

    animations = { enabled = true },

    dwindle = { preserve_split = true },

    misc = {
        disable_hyprland_logo = true,
        force_default_wallpaper = 0,
        focus_on_activate = true,
    },
})

hl.curve("out", { type = "bezier", points = { {0.16, 1}, {0.3, 1} } })
hl.animation({ leaf = "windows",    enabled = true, speed = 2.8, bezier = "out", style = "popin 88%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2.4, bezier = "out", style = "popin 90%" })
hl.animation({ leaf = "border",     enabled = true, speed = 4,   bezier = "out" })
hl.animation({ leaf = "fade",       enabled = true, speed = 2,   bezier = "out" })
hl.animation({ leaf = "workspaces",       enabled = true, speed = 2.6, bezier = "out", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 2.8, bezier = "out", style = "slidevert" })
-- Shell panels (layer surfaces): short pop-in, quick fade.
hl.animation({ leaf = "layers",     enabled = true, speed = 1.8, bezier = "out", style = "popin 94%" })
hl.animation({ leaf = "fadeLayers", enabled = true, speed = 1.5, bezier = "out" })

-- matugen palette (written by config/matugen/wallpaper.sh); overrides the border colors above.
local palette = os.getenv("HOME") .. "/.cache/rei/hypr-colors.lua"
local f = io.open(palette, "r")
if f then
    f:close()
    dofile(palette)
end
