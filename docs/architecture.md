# Architecture

## Repository layout

```
config/
  hypr/                    Hyprland (Lua, >= 0.57)
    hyprland.lua           entry: monitor, input, gestures; loads the modules, then user overrides
    look.lua               gaps, borders, rounding, opacity, blur, animations
    keybinds.lua           all binds; `--|` comments feed the cheat sheet
    windowrules.lua        floating dialogs, layer rules
    autostart.lua          wallpaper, shell, hypridle, keyring, clipboard watcher
    hyprlock.conf          lock screen
    hypridle.conf          lock / screen off / suspend timeouts
    scripts/lock-status.sh lock screen status lines
  quickshell/rei/
    shell.qml              entry: bar, OSD, popups, lazy panels, IPC
    ShellState.qml         shared UI state
    Prefs.qml              per-user shell preferences
    Theme.qml              colors, radii, font
    IconFont.qml           Tabler icon mapping
    bar/                   bar, pills, popups, calendar, tray, workspaces
    control/               Control Center and Settings window
      settings/            Settings pages
    launcher/              apps, clipboard, emoji
    notifs/                notification daemon and popups
    osd/                   volume / brightness OSD
    overlays/              window switcher, keybinding cheat sheet, session menu, polkit prompt, screenshot toast
    services/              brightness, resources, screen time, keybinds, live Hyprland options, updates
    scripts/               theming, thumbnails, recording, VPN, updates, settings writers
    assets/fonts/          Tabler icon fonts (MIT)
  matugen/                 wallpaper.sh, config.toml, templates/
  kitty/  fish/  starship.toml
scripts/                   setup backup and restore
install.sh  update.sh  packages.txt  packages-aur.txt
```

## State and user files

The repo holds defaults and is shared by every account. Generated and personal files stay out of it.

### `~/.config/rei/`: your changes

| File | Content |
|---|---|
| `settings.lua` | Hyprland options set in Settings |
| `keybinds.lua` | Rebinds, `["DEFAULT"] = "NEW"` |
| `apps.lua` | Default apps |
| `hypridle.conf` | Idle timeouts |
| `windowrules.lua` | Your window rules (after rei's) |
| `autostart.lua` | Your startup apps (`hl.on("hyprland.start", ...)`) |
| `hyprland.lua` | Your own Lua, loaded last |
| `shell.json` | Display name, bar resources, graphs, notification sound |
| `avatar.png` | Profile picture |

### `~/.cache/rei/`: generated

| Path | Content |
|---|---|
| `colors.json` | Shell palette |
| `hypr-colors.lua`, `kitty-theme.conf`, `hyprlock-colors.conf` | Palette per program |
| `gtk.css`, `qt6ct-colors.conf` | GTK and Qt palettes |
| `current_wallpaper`, `lock-wallpaper` | Saved wallpaper and lock screen link |
| `mode`, `scheme`, `cursor`, `cursor-size`, `icons`, `shell-icons` | Look choices |
| `thumbs/` | Wallpaper thumbnails |
| `clip/` | Clipboard image thumbnails |
| `recording` | Start time of the running recording, empty when idle |
| `tray-pinned` | Pinned tray items |
| `avatar.png` | Round profile picture for the shell |

Screen time is stored in `~/.local/share/rei/screentime.json`.

## Event-driven design

| Source | Drives |
|---|---|
| Hyprland IPC | Workspaces, focused monitor |
| PipeWire | Volume pill, sliders, OSD |
| D-Bus | Notifications, tray, MPRIS, battery, Bluetooth, power profiles |
| NetworkManager (Quickshell.Networking) | Network pill and Wi-Fi list |
| `FileView` watches (inotify) | Palette, preferences, keybinds, recording state |
| sysfs backlight via inotify | Brightness slider and OSD |

Some data has no change event and uses a timer: CPU, memory and temperature (every few seconds),
disk use (every minute, while shown in the bar), screen time (saved every minute), and the
recording clock (only while recording). Wi-Fi scanning and Bluetooth discovery run only while
their list is open.

## Lazy loading

The Control Center, Settings, launcher, cheat sheet and switcher are each behind a `LazyLoader`
bound to a flag in `ShellState`. Closed, they have no window. Settings loads only the visible page.
Bar popups, the OSD and notification popups create their windows only while shown.

## Software rendering

`shell.qml` sets `QT_QUICK_BACKEND=software`. This has consequences for contributors:

- No shader items (`MultiEffect`, `layer.effect`, `ShaderEffect`, `ClippingRectangle`): they draw
  nothing.
- No live window previews (`ScreencopyView` needs GL). The switcher draws a map from window
  geometry instead.
- Round images are cut beforehand by ImageMagick.
- Full-size wallpapers are never decoded in the shell.

Blur belongs to Hyprland and applies to windows; shell surfaces are opaque.

Start or restart the shell through `scripts/shell.sh`, which passes the icon theme.
