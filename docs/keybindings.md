# Keybindings

Taken from [`keybinds.lua`](../config/hypr/keybinds.lua). These are the defaults: `Super + /` shows yours,
and Settings (`Super + I`) > Keybindings rebinds them. Entries covering several keys are read-only there.

## Shell

| Keys | Action |
|---|---|
| `Super (tap)` | App launcher |
| `Super + Space` | App launcher |
| `Super + A` | Control Center |
| `Super + N` | Control Center |
| `Super + I` | Settings |
| `Super + ,` | Settings |
| `Super + /` | Keybinding cheat sheet |
| `Ctrl + Super + T` | Change wallpaper |
| `Ctrl + Super + R` | Restart rei shell |
| `Ctrl + Alt + Delete` | Session menu |
| `Ctrl + Shift + Alt + Delete` | Exit Hyprland |

## Utilities

| Keys | Action |
|---|---|
| `Super + V` | Clipboard history |
| `Super + .` | Emoji picker |
| `Super + Shift + S` | Screen snip >> clipboard |
| `Super + Shift + X` | Text recognition (OCR) >> clipboard |
| `Super + Shift + R` | Record region (again to stop) |
| `Super + Alt + R` | Record screen (again to stop) |
| `Super + Shift + C` | Pick color >> clipboard |
| `Print` | Screenshot >> clipboard |
| `Ctrl + Print` | Screenshot >> clipboard & ~/Pictures/Screenshots |

## Screen

| Keys | Action |
|---|---|
| `Super + -` | Zoom out |
| `Super + =` | Zoom in |
| `Brightness keys` | Brightness up / down |

## Media

| Keys | Action |
|---|---|
| `Volume keys` | Volume up / down (2%, up to 150%) |
| `Super + Shift + N` | Next track |
| `Super + Shift + B` | Previous track |
| `Super + Shift + P` | Play / pause |
| `Super + Shift + M` | Toggle mute |
| `Super + Alt + M` | Toggle mic |

## Window

| Keys | Action |
|---|---|
| `Super + LMB / MMB drag` | Move |
| `Super + RMB drag` | Resize |
| `Super + Arrows / [ ]` | Focus in direction |
| `Super + Shift + Arrows` | Move in direction |
| `Super + Alt + Arrows` | Resize (hold to repeat) |
| `Alt + Tab` | Switch windows across workspaces (hold Alt, Tab again for next) |
| `Alt + Shift + Tab` | Switch windows, backwards |
| `Super + Q` | Close |
| `Super + Shift + Alt + Q` | Force kill (click a window) |
| `Super + ; / '` | Adjust split ratio |
| `Super + Alt + Space` | Float / tile |
| `Super + D` | Maximize |
| `Super + F` | Fullscreen |
| `Super + Alt + F` | Fullscreen spoof |
| `Super + P` | Pin |
| `Ctrl + Super + \` | Resize to 640x480 |
| `Super + Alt + 1..0` | Send to workspace (stay) |
| `Super + Shift + 1..0` | Move to workspace (follow) |
| `Super + Shift + Scroll / PgUp / PgDn` | Send to workspace left / right |
| `Super + Alt + S` | Send to scratchpad |

## Workspace

| Keys | Action |
|---|---|
| `Super + 1..0` | Focus |
| `Ctrl + Super + Left / Right` | Focus left / right |
| `Super + Scroll / PgUp / PgDn` | Focus left / right |
| `Super + S` | Toggle scratchpad |

## Session

| Keys | Action |
|---|---|
| `Super + Alt + F1` | Toggle VM passthrough (disables all binds) |
| `Super + L` | Lock |
| `Super + Shift + L` | Sleep |
| `Ctrl + Shift + Alt + Super + Delete` | Shut down |

## App

| Keys | Action |
|---|---|
| `Super + Return / T, Ctrl + Alt + T` | Terminal |
| `Super + E` | File manager |
| `Super + Shift + E` | Terminal file manager |
| `Super + W / B` | Browser |
| `Super + C` | Code editor |
| `Super + X` | Text editor |
| `Ctrl + Super + V` | Volume mixer |
| `Ctrl + Shift + Escape` | Task manager |

## Alternate keys

Extra binds that have no cheat sheet entry of their own.

| Keys | Action |
|---|---|
| Media keys (`Next`, `Prev`, `Play`, `Pause`, `Mute`, `MicMute`) | Same as the `Super + Shift` / `Super + Alt` media binds |
| `Super + Shift + Alt + Mouse forward / back` | Next / previous track |
| `Alt + Mute key` | Toggle mic |
| `Super + Keypad 1..0` | Focus workspace |
| `Super + Alt + Keypad 1..0` | Send window to workspace |
| `Super + Keypad - / +` | Zoom out / in |
| `Super + Alt + Scroll / PgUp / PgDn` | Send window left / right |
| `Ctrl + Super + Shift + Left / Right` | Send window left / right |
| `Ctrl + Super + Alt + Left / Right` | Previous / next occupied workspace on this monitor |
| `Ctrl + Super + Up / Down` | Jump 5 workspaces back / forward |
| `Ctrl + Super + [ / ]`, `Ctrl + Super + Scroll / PgUp / PgDn` | Focus left / right workspace |
| `Ctrl + Super + S`, `Super + Mouse back` | Toggle scratchpad |
| `Alt + F4` | Reminder to use `Super + Q` (the key still reaches the app) |
| `Super + Escape` | Leave shortcut recording if it gets stuck |

## Touchpad gestures

From [`hyprland.lua`](../config/hypr/hyprland.lua).

| Gesture | Action |
|---|---|
| 3-finger swipe | Move window |
| 3-finger pinch | Fullscreen |
| 4-finger horizontal | Switch workspace |
| 4-finger up or down | Control Center |
