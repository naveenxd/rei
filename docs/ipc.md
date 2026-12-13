# IPC

The shell is controlled with `qs -c rei ipc call <target> <function>`. Only `screenshot show`
takes an argument. The handlers are in [`shell.qml`](../config/quickshell/rei/shell.qml).

| Command | Effect |
|---|---|
| `qs -c rei ipc call launcher apps` | Open the app launcher |
| `qs -c rei ipc call launcher clipboard` | Open clipboard history |
| `qs -c rei ipc call launcher emoji` | Open the emoji picker |
| `qs -c rei ipc call control toggle` | Toggle the Control Center |
| `qs -c rei ipc call settings toggle` | Toggle Settings (opens on Home) |
| `qs -c rei ipc call settings wallpapers` | Open the wallpaper picker |
| `qs -c rei ipc call settings keybinds` | Open the keybinding editor |
| `qs -c rei ipc call settings updates` | Open the Updates page |
| `qs -c rei ipc call settings about` | Open the About page |
| `qs -c rei ipc call session toggle` | Toggle the session menu (also `open`, `close`) |
| `qs -c rei ipc call keybinds toggle` | Toggle the cheat sheet |
| `qs -c rei ipc call -- screenshot show <file>` | Show the screenshot toast (`scripts/screenshot.sh`) |
| `qs -c rei ipc call screenshot dismiss` | Close the screenshot toast |
| `qs -c rei ipc call switcher next` | Open the window switcher or step forward |
| `qs -c rei ipc call switcher prev` | Open the window switcher or step back |
| `qs -c rei ipc call switcher commit` | Focus the selected window |
| `qs -c rei ipc call switcher cancel` | Close the switcher |

Calling the launcher mode that is already open closes it. Without `Alt` held, `switcher next` and
`prev` act as a quick tap and focus the window at once.

`qs -c rei ipc show` lists the targets of the running shell. That is also why `screenshot show`
needs the `--`: without it `qs` reads `show` as its own subcommand.

## Global shortcuts

`Alt + Tab` uses Hyprland global shortcuts instead of spawning a process:
`quickshell:switcherNext`, `quickshell:switcherPrev` and `quickshell:altHeld`.
