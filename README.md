# kittpicc

An fzf-based session picker for [kitty](https://sw.kovidgoyal.net/kitty/). Open, focus, create, rename, and delete named kitty sessions from a single overlay without leaving the keyboard.

Each session is a persistent `.kitty-session` file — a set of tabs, splits, working directory, and startup command. kittpicc tracks all sessions in a central `kittpicc.toml` and rewrites each session file from that config at launch time, so you can update a session's working directory or program in one place and have it take effect the next time the session opens.

![kittpicc picker](kittpicc.png)

## Prerequisites

- [kitty](https://sw.kovidgoyal.net/kitty/) terminal
- [fzf](https://github.com/junegunn/fzf) ≥ 0.53
- [bat](https://github.com/sharkdp/bat) — syntax-highlighted previews
- [xdotool](https://github.com/jordansissel/xdotool) — active window detection
- A [Nerd Font](https://www.nerdfonts.com/) for the session status icons

## Installation

```bash
git clone https://codeberg.org/pat-riot-66/kittpicc.git ~/.local/share/kittpicc
bash ~/.local/share/kittpicc/install.sh
```

`install.sh` creates `~/.config/kittpicc/`, symlinks the scripts from `~/.local/share/kittpicc/scripts/`, copies the session template, seeds a `kittpicc.toml` from the example, and adds a starter **kittpicc config** session that opens `kittpicc.toml` in nvim — so the picker isn't empty and the config is one keypress away.

> **Developers:** clone to `~/Projects/kittpicc` instead — `install.sh` works from any location.

Then add to `~/.config/kitty/kitty.conf`:

```
map f4 launch --type=overlay bash ~/.config/kittpicc/scripts/kittpicc.sh
```

Or bind a system keyboard shortcut to open kittpicc in a new kitty window:

```
kitty bash -lc "bash ~/.config/kittpicc/scripts/kittpicc.sh"
```

## How it works

When you open the picker, all `.kitty-session` files in `~/.config/kittpicc/sessions/` are listed. Sessions that have a running kitty window appear first with a filled circle icon; inactive sessions follow with an outline icon. Type to filter by name.

Selecting a session:
- **Active session** — the running kitty window is focused via `xdotool`.
- **Inactive session** — the session file is rewritten from `kittpicc.toml` (updating cwd and program if changed), then `kitty --session` opens it.

The right-hand preview shows the primary file the session opens (auto-detected from the launch line), or the `.kitty-session` file itself as a fallback.

## Picker keybindings

| Key | Action |
|-----|--------|
| `↵` | Launch inactive session / focus active session |
| `C-n` | New session from file — opens a file picker, creates a session from the chosen file |
| `C-b` | Build session — opens a blank kitty window; arrange tabs/splits, then press `F1` to save |
| `C-r` | Rename session — type a new display name, `↵` to confirm, `C-r` to cancel |
| `A-d` | Delete session immediately (active sessions are refused) |
| `C-p` | Toggle preview between the primary file and the raw `.kitty-session` config |
| `C-/` | Cycle preview pane: right → bottom → hidden |
| `esc` | Close picker |

## kittpicc.toml

`~/.config/kittpicc/kittpicc.toml` is the source of truth. Every `[[session]]` block maps a session file to a display name, working directory, and startup command. kittpicc rewrites the session file from these values each time a session is launched, so changes made in TOML take effect without manually editing `.kitty-session` files.

```toml
[picker]
extensions = ["py", "sh", "toml", "conf", "md", "lua", "js", "ts", "json", "yaml", "yml"]
maxdepth = 3
exclude = ["OneDrive", "node_modules", ".git", ".cache", ".npm"]

[[session]]
file = "my-project"        # matches my-project.kitty-session in sessions/
name = "My Project"        # display name shown in the picker
cwd = "~/Projects/my-project"
program = "nvim"
args = ["main.py"]
```

Sessions without a TOML entry are still shown in the picker — their filename is used as the label and they are launched as-is without rewriting.

### `[picker]` section

Controls the file picker opened by `C-n`:

- `extensions` — file types to list (space- or comma-separated)
- `maxdepth` — how deep to search below the launch directory (default: 3)
- `exclude` — directory names to skip entirely (e.g. `node_modules`, `.git`)

## Session files

Session files live in `~/.config/kittpicc/sessions/` and use the [kitty session syntax](https://sw.kovidgoyal.net/kitty/overview/#startup-sessions).

Example:

```
cd ~/Projects/my-project

launch nvim main.py
```

### Preview hint

By default, kittpicc infers the preview file from the first `nvim` launch line. To override this, add a comment at the top of the session file:

```
# kittpicc-preview: ~/Projects/my-project/README.md
```

bat will then preview that file instead, with syntax highlighting.

### Creating a session from a file (`C-n`)

Press `C-n` in the picker. An fzf file browser opens rooted at the working directory of the terminal that launched kittpicc. The file list respects the `extensions`, `maxdepth`, and `exclude` settings from `kittpicc.toml`. Select a file and press `↵` — kittpicc creates a session that opens that file in nvim, adds a `[[session]]` entry to `kittpicc.toml`, and launches it immediately.

If the name derived from the filename already exists, a numeric suffix is added (e.g. `main-2`).

### Building a session interactively (`C-b`)

Press `C-b`, type a session name, and press `↵`. A blank kitty window opens with `F1` pre-mapped to `save_as_session`. Arrange your tabs, splits, and programs exactly as you want them, then press `F1`. kittpicc detects the saved file, normalises vim binary paths and injected title flags, and updates `kittpicc.toml` automatically. The watcher runs in the background for up to an hour, so you can press `F1` multiple times to update the layout.

### Renaming a session (`C-r`)

Press `C-r` on a session. The input box switches to rename mode — type the new display name and press `↵`. The `name` field in `kittpicc.toml` is updated and the picker reloads with the cursor on the renamed session. Press `C-r` again to cancel without changing anything.

### Deleting a session (`A-d`)

Press `A-d` on a session. The `.kitty-session` file and the TOML entry are removed immediately. Active sessions (those with a running kitty window) cannot be deleted — close the window first.

## Project structure

```
kittpicc/
├── install.sh
├── kittpicc.example.toml
├── kitty.conf.snippet
├── templates/
│   └── session.template
└── scripts/
    ├── kittpicc.sh                # main picker: fzf setup, session launch/focus
    ├── kittpicc-list.sh           # builds the fzf item list (active first, then inactive)
    ├── kittpicc-select.sh         # load-event handler: resize preview, apply post-rename focus
    ├── kittpicc-preview.sh        # resolves and renders the bat preview for a session
    ├── kittpicc-preview-toggle.sh # C-p: toggles between file preview and session config
    ├── kittpicc-build-toggle.sh   # C-b: toggles build mode
    ├── kittpicc-rename-toggle.sh  # C-r: toggles rename mode, saves session key to temp file
    ├── kittpicc-enter.sh          # dispatches enter key by mode (preview/config/build/rename)
    ├── kittpicc-focus.sh          # updates the header when the cursor moves to a new session
    ├── kittpicc-delete.sh         # A-d: deletes session file and TOML entry immediately
    ├── kittpicc-new-from-cwd.sh   # C-n: file picker that creates a session from a chosen file
    ├── kittpicc-do-create.sh      # creates a session file from the template
    ├── kittpicc-do-build.sh       # launches the build window and runs the background watcher
    └── kittpicc-config.sh         # kittpicc.toml reader/writer (list/get/add/delete/rename/detect)
```

## License

MIT
