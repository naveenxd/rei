hl.config({
    general = {
        gaps_in = 4,
        gaps_out = 10,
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
        rounding = 22,
        rounding_power = 2.5,
        -- Translucency is what makes blur visible; values from end-4.
        active_opacity = 0.98,
        inactive_opacity = 0.94,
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
        shadow = { enabled = true, range = 18, render_power = 3, color = "rgba(00000038)" },
    },

    animations = { enabled = true },

    dwindle = { preserve_split = true },

    misc = {
        disable_hyprland_logo = true,
        force_default_wallpaper = 0,
    },
})

hl.curve("out", { type = "bezier", points = { {0.23, 1}, {0.32, 1} } })
hl.animation({ leaf = "windows",    enabled = true, speed = 3, bezier = "out", style = "popin 96%" })
hl.animation({ leaf = "border",     enabled = true, speed = 5, bezier = "out" })
hl.animation({ leaf = "fade",       enabled = true, speed = 2, bezier = "out" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3, bezier = "out", style = "slide" })
-- Shell panels (layer surfaces): short pop-in, quick fade.
hl.animation({ leaf = "layers",     enabled = true, speed = 2, bezier = "out", style = "popin 98%" })
hl.animation({ leaf = "fadeLayers", enabled = true, speed = 1.5, bezier = "out" })

-- matugen palette (written by config/matugen/wallpaper.sh); overrides the border colors above.
local palette = os.getenv("HOME") .. "/.cache/rei/hypr-colors.lua"
local f = io.open(palette, "r")
if f then
    f:close()
    dofile(palette)
end
