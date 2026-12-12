# rei

A lightweight Hyprland + Quickshell desktop for modest hardware (built on an Intel i5-1155G7
with Iris Xe and 8 GB RAM). Material You colors from the wallpaper (matugen), a single
floating bar, a Control Center, a native launcher, and a settings window — without the
weight of a full desktop shell.

## Footprint

| | RSS |
|---|---|
| rei shell (`qs -c rei`), idle | ~85–105 MB |
| rei shell, Settings or launcher open | ~105–117 MB |
| end-4 (illogical-impulse) `quickshell` on the same machine | ~140–190 MB, plus helper processes |

How rei stays small:
- Qt Quick runs on the software renderer (`QT_QUICK_BACKEND=software`); the GL stack alone costs ~80 MB.
- Every popup, panel and modal is lazy-loaded and holds nothing while closed.
- No polling: Hyprland IPC, PipeWire, D-Bus and inotify (`FileView`, sysfs backlight) drive updates.
- No screencopy thumbnails, no QML blur or shaders. Wallpaper thumbnails are made once by ImageMagick, out of process.
- Only windows are translucent and blurred (Hyprland, end-4 strength); shell surfaces are opaque.

## Layout

```
config/
  hypr/         Hyprland (Lua config, Hyprland >= 0.57): hyprland.lua requires look, keybinds,
                windowrules, autostart. hyprlock.conf / hypridle.conf: lock screen and idle.
  quickshell/rei/
    shell.qml   entry: bar, OSD, notifications, lazy Control Center / Settings / launcher, IPC
    bar/ osd/ notifs/ control/ launcher/ services/ scripts/
  matugen/      wallpaper.sh (wallpaper backend + theme) and color templates
  kitty/ fish/ starship.toml   terminal, shell, prompt
  wlogout/      session menu
scripts/migrate-from-end4.sh   switch an account from end-4 to rei and back
```

Generated per-user files live in `~/.cache/rei/` (colors, kitty theme, hyprlock colors,
thumbnails, current wallpaper, mode and scheme).

## Install (fresh Arch)

```sh
git clone <this repo> ~/rei && cd ~/rei
./install.sh --packages   # pacman packages from packages.txt, then links configs
```

Install the AUR packages listed at the bottom of `packages.txt` with your AUR helper.
`install.sh` (without `--packages`) only links configs: existing `~/.config` entries are moved to
`<name>.bak.<timestamp>`. It also creates `~/Pictures/Wallpapers` and `~/.cache/rei` and
generates a fallback palette, so the first login has no missing files. Log in to Hyprland,
then choose a wallpaper in Settings (`Super + I`).

Each account should use its own clone: Settings writes into `config/hypr/*.lua`.

## Migrate from end-4

```sh
./scripts/migrate-from-end4.sh            # asks first; backs up, stops end-4's shell, installs rei
./scripts/migrate-from-end4.sh --restore  # puts the end-4 configs back from the latest backup
```

Backups go to `~/.local/share/rei-migration/<timestamp>/`: every `~/.config` entry rei replaces
(symlinks stay symlinks) and `~/.local/state/quickshell`. Log out and back in after either.

## Keybindings

Full, searchable list: `Super + /` (Settings > Keybindings, read from `keybinds.lua`).

| Keys | Action |
|---|---|
| `Super` (tap), `Super + Space` | App launcher |
| `Super + V` / `Super + .` | Clipboard history / emoji |
| `Super + A` | Control Center (Wi-Fi and Bluetooth lists, VPN, stay awake, power profile, sliders, notifications) |
| `Super + I` | Settings (keybindings are editable there) |
| `Super + /` | Keybinding cheat sheet |
| `Alt + Tab` | Switch windows across all workspaces (hold Alt) |
| `Super + Return` / `Super + E` / `Super + Shift + E` | Terminal / file manager / yazi |
| `Super + Q` | Close window |
| `Super + 1..0`, `Super + Shift + 1..0` | Workspace / move window |
| `Super + Shift + S`, `Print` | Region / full screenshot |
| `Super + Shift + R` / `Super + Alt + R` | Record region / screen (again, or the red bar pill, to stop) |
| `Super + L` | Lock (hyprlock) |
| `Ctrl + Alt + Delete` | Session menu (wlogout) |
| `Ctrl + Super + R` | Restart the shell |

## IPC

```sh
qs -c rei ipc call control toggle
qs -c rei ipc call settings toggle|wallpapers|keybinds
qs -c rei ipc call launcher apps|clipboard|emoji
qs -c rei ipc call keybinds toggle
qs -c rei ipc call switcher next|prev|commit|cancel
```
