-- Crisp look: subtle window blur (Hyprland only, see CLAUDE.md), no shadows.
hl.config({
    general = {
        gaps_in = 4,
        gaps_out = 8,
        border_size = 2,
        col = {
            active_border = "rgba(cba6f7ee)",
            inactive_border = "rgba(313244aa)",
        },
        layout = "dwindle",
    },

    decoration = {
        rounding = 10,
        -- Translucency is what makes blur visible; values from end-4.
        active_opacity = 0.90,
        inactive_opacity = 0.80,
        blur = {
            enabled = true,
            size = 5,
            passes = 2,
            vibrancy = 0.16,
            new_optimizations = true,
            xray = false,
            popups = true,
        },
        shadow = { enabled = false },
    },

    animations = { enabled = true },

    dwindle = { preserve_split = true },

    misc = {
        disable_hyprland_logo = true,
        force_default_wallpaper = 0,
    },
})

hl.curve("out", { type = "bezier", points = { {0.23, 1}, {0.32, 1} } })
hl.animation({ leaf = "windows",    enabled = true, speed = 4, bezier = "out", style = "popin 90%" })
hl.animation({ leaf = "border",     enabled = true, speed = 5, bezier = "out" })
hl.animation({ leaf = "fade",       enabled = true, speed = 3, bezier = "out" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "out", style = "slide" })

-- matugen palette (written by config/matugen/wallpaper.sh); overrides the border colors above.
local palette = os.getenv("HOME") .. "/.cache/rei/hypr-colors.lua"
local f = io.open(palette, "r")
if f then
    f:close()
    dofile(palette)
end
