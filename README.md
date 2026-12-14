<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/logo-dark.svg">
  <img src="assets/logo.svg" alt="rei logo" width="120">
</picture>

# rei

A minimal Hyprland + Quickshell desktop that themes itself from your wallpaper and stays out of the way.

![Hyprland >= 0.57](https://img.shields.io/badge/Hyprland-%E2%89%A5%200.57-333333?style=flat-square&labelColor=000000)
![Quickshell](https://img.shields.io/badge/shell-Quickshell-333333?style=flat-square&labelColor=000000)
![Arch Linux](https://img.shields.io/badge/distro-Arch%20Linux-333333?style=flat-square&labelColor=000000)
![Active development](https://img.shields.io/badge/status-WIP%20%2F%20active%20development-333333?style=flat-square&labelColor=000000)

[Showcase](#showcase) • [Features](#features) • [Installation](#installation) • [Shortcuts](#shortcuts) • [Docs](#docs)

</div>

> [!NOTE]
> **rei is under active development.** Features, defaults and config layout can still change
> between commits. It is built for Arch and Arch-based distributions; try `./install.sh --dry-run`
> first to see what it will touch.

## Showcase

### Desktop & floating bar

<table>
  <tr>
    <td width="50%"><img src="assets/screenshots/desktop.png" alt="Tiled translucent windows under the floating bar" width="100%"></td>
    <td width="50%"><img src="assets/screenshots/bar.png" alt="Bar with workspaces, clock, resources, tray and status pills" width="100%"></td>
  </tr>
  <tr>
    <td align="center"><sub>Translucent, rounded Hyprland windows under one floating bar</sub></td>
    <td align="center"><sub>Workspaces with app icons, resources, tray and status pills</sub></td>
  </tr>
</table>

### Control Center & OSD

<table>
  <tr>
    <td width="50%"><img src="assets/screenshots/control-center.png" alt="Control Center with toggles, sliders, media and notifications" width="100%"></td>
    <td width="50%"><img src="assets/screenshots/osd-notifications.png" alt="Volume OSD and notification popup" width="100%"></td>
  </tr>
  <tr>
    <td align="center"><sub>Quick toggles, network sheets, sliders and notification history</sub></td>
    <td align="center"><sub>Minimal volume and brightness OSD, notification popups</sub></td>
  </tr>
</table>

### Native launcher & switcher

<table>
  <tr>
    <td width="50%"><img src="assets/screenshots/launcher-apps.png" alt="App launcher" width="100%"></td>
    <td width="50%"><img src="assets/screenshots/launcher-clipboard.png" alt="Clipboard history with preview" width="100%"></td>
  </tr>
  <tr>
    <td align="center"><sub>App search</sub></td>
    <td align="center"><sub>Clipboard history with text and image preview</sub></td>
  </tr>
  <tr>
    <td width="50%"><img src="assets/screenshots/launcher-emoji.png" alt="Emoji picker" width="100%"></td>
    <td width="50%"><img src="assets/screenshots/switcher.png" alt="Alt+Tab window switcher" width="100%"></td>
  </tr>
  <tr>
    <td align="center"><sub>Emoji picker</sub></td>
    <td align="center"><sub>Alt+Tab across all workspaces</sub></td>
  </tr>
</table>

### Settings & dynamic theming

<table>
  <tr>
    <td width="50%"><img src="assets/screenshots/settings-wallpaper.png" alt="Wallpaper gallery and color schemes" width="100%"></td>
    <td width="50%"><img src="assets/screenshots/settings-keybinds.png" alt="Keybinding editor" width="100%"></td>
  </tr>
  <tr>
    <td align="center"><sub>Wallpaper picker with live <code>matugen</code> palettes</sub></td>
    <td align="center"><sub>Record a new shortcut and apply it at once</sub></td>
  </tr>
</table>

## Features

### Wallpaper picker

`Ctrl + Super + T` opens one row per folder of `~/Pictures/Wallpapers`, with a filter, Random and Dark / Light. Arrows move, `Enter` applies.

### Floating top bar

One bar on every monitor.

- **Distro logo:** opens the app launcher.
- **Workspaces:** at least five, growing to ten. Occupied ones show the main app's icon, with a
  window-count badge and an urgent marker. Click or scroll to switch.
- **Clock:** time and date, with a month calendar on hover.
- **Resources:** CPU, memory, swap and disk, each optional. Hover for a small system monitor with
  CPU temperature and optional live graphs.
- **Recording pill:** appears while recording, with elapsed time. Click to stop.
- **System tray:** pin items to the bar; the rest sit behind an arrow. Menus, submenus, checkboxes
  and radio items are drawn by the shell.
- **Status pills:** volume (scroll, click to mute, hover slider), network (hover for signal and
  interface), battery on laptops (hover for time left, warns when low).
- **Indicators:** Do Not Disturb and Stay awake appear while on; click to turn off.
- **Scroll the empty bar:** left half changes brightness, right half changes volume.

### Control Center, notifications and OSD

- **Header:** profile picture, name, host and uptime, with reload, settings, lock and power buttons.
- **Wi-Fi:** toggle, plus an inline network list with password entry, connect and disconnect.
- **Bluetooth:** toggle, plus an inline device list that pairs and connects, with battery level
  where the device reports it.
- **VPN tile:** toggles Cloudflare WARP or Tailscale, whichever is installed.
- **Stay awake:** holds a systemd idle and sleep inhibitor.
- **Night Light** (`hyprsunset`) and **Do Not Disturb**.
- **Power profiles:** Saver, Balanced, and Performance where the hardware offers it.
- **Sliders:** output volume and screen brightness.
- **Media card:** MPRIS artwork, title, artist, previous, play/pause and next.
- **Notifications:** rei is the notification daemon. Popups show images and action buttons, pause
  while hovered, and critical ones stay. History keeps the last 25, with per-item dismiss and
  clear all. An optional sound plays for new ones.
- **OSD:** a click-through pill for volume and brightness on the focused monitor.

### Native launcher

Three modes, each on its own key, all keyboard driven.

- **Apps** (`Super`): ranked search over names, generic names and keywords, with subsequence
  matching (`ffx` finds Firefox).
- **Clipboard** (`Super + V`): `cliphist` history with a preview pane, image thumbnails and a
  wipe button.
- **Emoji** (`Super + .`): searchable grid; Enter copies.
- **Navigation:** arrows, `Tab` / `Shift + Tab`, `Enter`, `Esc`, or the mouse.

### Settings

Open with `Super + I`. Nine pages:

| Page | What it does |
|---|---|
| **Home** | Current wallpaper; Dark / Light; volume and brightness; screen time; update check for rei, pacman, AUR and Flatpak, with health notes |
| **Appearance** | Dark / Light; color schemes Wallpaper, Fidelity, Tonal, Expressive and Mono; gaps, border, rounding, opacity and blur; cursor theme and size; icon theme |
| **Displays & Input** | Monitor details; natural scroll, scroll speed, key repeat rate and delay |
| **Sound & Power** | Output and input device and volume; notification sound; brightness; lock, screen-off and suspend timeouts |
| **Apps & Terminal** | Default terminal, file managers, browser, editors, volume mixer and task manager |
| **Keybindings** | Search, filter by category, record or type a new shortcut, with conflict detection |
| **Wellbeing** | Screen time today, the last 7 days and per app; kept on this computer for 30 days |
| **Features** | Window background (opaque, clear or blurred), animations, bar items, screen time, update checks and notification sounds |
| **About** | rei and distro marks (two styles), system information with a copy button |

The sidebar also sets your display name and profile picture, which the lock screen uses.

Changes are saved per user in `~/.config/rei/`, so updating the repo never overwrites them.

### Extras

- **Alt+Tab switcher:** windows across all workspaces, most recent first, each card showing a map
  of its workspace. Release `Alt` to pick.
- **Keybinding cheat sheet** (`Super + /`): searchable, generated from `keybinds.lua`.
- **Capture tools:** region and full screenshots, screen recording, OCR to clipboard, color picker
  and screen zoom.

### Adaptive Material You theming

`config/matugen/wallpaper.sh` sets the wallpaper (`awww`, `swww`, `hyprpaper` or `swaybg`),
runs `matugen` and writes the palette to `~/.cache/rei/`.

- Recolors the shell, Hyprland borders, Kitty, `hyprlock`, and GTK and Qt apps.
- The shell, Hyprland and Kitty reload live; no logout needed.
- Dark and light mode also switch the GTK theme and icon variant.
- Gallery thumbnails are made once by ImageMagick in `~/.cache/rei/thumbs/`.
- The last wallpaper is restored at login.

### Hyprland & environment

- **Modular Lua config:** `hyprland.lua` loads `look.lua`, `keybinds.lua`, `windowrules.lua` and
  `autostart.lua`, then your overrides from `~/.config/rei/` (`windowrules.lua`, `autostart.lua`,
  `hyprland.lua`; `install.sh` writes commented starters), which `git pull` never touches.
- **Touchpad gestures** for moving windows, fullscreen, workspaces and the Control Center.
- **Lock screen** (`hyprlock`): clock, date, avatar, password field, failed-attempt and lockout
  messages, Caps Lock warning, keyboard layout and battery.
- **Idle** (`hypridle`): lock, then screen off, then suspend.
- **Session menu** (`Ctrl + Alt + Delete`, or the power button in the Control Center): lock,
  logout, suspend, reboot, shutdown; keys `1`-`5`, arrows or `h`/`l`, `Enter`, `Esc`.
- **Terminal:** Kitty with in-terminal search, fish, and a compact Starship prompt.

## Installation

```sh
git clone https://github.com/naveenxd/rei.git ~/rei
cd ~/rei
./install.sh
```

Run it as your normal user. It first shows your system (laptop or desktop, Bluetooth, login
screen, other desktops, browser) and a setup menu: browser (Firefox, Zen or none, skipped when one
is installed), OCR, Bluetooth and power services, login screen and fish as login shell. Defaults
follow the hardware. Then:

1. Updates the system and installs [`packages.txt`](packages.txt) plus your choices.
2. Installs [`packages-aur.txt`](packages-aur.txt) with `paru` or `yay`, building `yay-bin` if you
   have neither.
3. Sets up `greetd` + `tuigreet` if you have no display manager, then enables NetworkManager (and
   Bluetooth and power profiles if chosen).
4. Links the configs into `~/.config` and generates the first palette.

Build output goes to `~/.local/share/rei/install-<timestamp>.log`; on an error the installer names
the failed step and shows the end of the log. It ends with a summary and the main keys. Anything it
replaces is moved to `<name>.bak.<timestamp>`. The links point into the clone, so keep it where it
is. Later, `./update.sh` pulls the latest rei, re-links, installs any missing `packages.txt` packages on prompt (`--yes` asks nothing, `--dry-run` previews), and reloads the shell.

| Option | Effect |
|---|---|
| `--links-only` | Only link configs and prepare the theme cache |
| `--dry-run` | Show the menu and every step, change nothing |
| `--yes` | No menu or questions, take the defaults (sudo still asks for your password) |
| `--no-dm` | Skip the login screen; start with `start-hyprland` |

**First login:** put images in `~/Pictures/Wallpapers`, press `Super + I` and pick one.

### Backing up and restoring an existing setup

```sh
./scripts/migrate-from-end4.sh             # back up, then install rei
./scripts/migrate-from-end4.sh --restore   # put the latest backup back
```

Both ask before doing anything. Backups go to `~/.local/share/rei-migration/<timestamp>/`.

- **Backed up:** `~/.config/{hypr,kitty,fish,matugen,quickshell,starship.toml}` and
  `~/.local/state/quickshell`. Symlinks stay symlinks.
- **Then:** it stops the running `quickshell` process, runs `install.sh` and generates a palette.
- **Restore:** current entries are renamed to `<name>.rei.<timestamp>` and the backup is copied
  back. `~/.local/state/quickshell` is **replaced** by the backed-up copy.
- Restore does not undo system changes (packages, services, login screen, login shell).
- Restore uses the newest backup. If you ran the first command twice, the newest one holds rei
  itself; restore by hand from the older folder.

## Shortcuts

`Super + /` opens the full searchable cheat sheet.

| Keys | Action |
|---|---|
| `Super` (tap) / `Super + Space` | App launcher |
| `Super + V` / `Super + .` | Clipboard history / emoji |
| `Super + A` | Control Center |
| `Super + I` | Settings |
| `Alt + Tab` | Switch windows |
| `Super + Return` / `Super + E` / `Super + W` | Terminal / files / browser |
| `Super + Q` | Close window |
| `Super + 1..0` / `Super + Shift + 1..0` | Focus / move to workspace |
| `Super + Shift + S` / `Print` | Region / full screenshot to clipboard |
| `Super + Shift + R` | Record region (again to stop) |
| `Super + L` | Lock |
| `Ctrl + Alt + Delete` | Session menu |
| `Ctrl + Super + R` | Restart the shell |

## Docs

- [Architecture](docs/architecture.md): file layout, state, event sources and rendering
- [Keybindings](docs/keybindings.md): every shortcut and gesture
- [IPC](docs/ipc.md): control the shell from scripts
