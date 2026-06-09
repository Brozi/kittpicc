# kittpicc

An fzf-based session picker for [kitty](https://sw.kovidgoyal.net/kitty/). Launch, focus, create, and manage named kitty sessions from a single overlay.

![kittpicc picker](kittpicc.png)

## Prerequisites

- [kitty](https://sw.kovidgoyal.net/kitty/) terminal
- [fzf](https://github.com/junegunn/fzf) ≥ 0.53
- [bat](https://github.com/sharkdp/bat) — syntax-highlighted previews
- [xdotool](https://github.com/jordansissel/xdotool) — window detection
- A [Nerd Font](https://www.nerdfonts.com/) for the session status icons

## Installation

```bash
git clone https://github.com/patm66/kittpicc.git ~/.local/share/kittpicc
bash ~/.local/share/kittpicc/install.sh
```

`install.sh` creates `~/.config/kittpicc/`, symlinks the scripts from `~/.local/share/kittpicc/scripts/`, copies the session template, and seeds a `kittpicc.toml` from the example.

> **Developers:** clone to `~/Projects/kittpicc` instead — `install.sh` works from any location.

Then add to `~/.config/kitty/kitty.conf`:

```
map f4 launch --type=overlay bash ~/.config/kittpicc/scripts/kittpicc.sh
```

Or, to open from a system keyboard shortcut:

```
kitty bash -lc "bash ~/.config/kittpicc/scripts/kittpicc.sh"
```

## Picker keybindings

| Key | Action |
|-----|--------|
| `↵` | Launch inactive session / focus active session |
| `C-n` | New session — type a name, `↵` creates it from template |
| `C-b` | Build session — opens a blank kitty window; press `F1` to save the layout |
| `C-d` | Delete session (two-step confirmation) |
| `C-p` | Toggle preview between file content and kitty session config |
| `C-/` | Hide / show preview pane |
| `esc` | Close picker |

Active sessions are shown with a filled circle icon; inactive with an outline.

## kittpicc.toml

`~/.config/kittpicc/kittpicc.toml` is the source of truth for session display names, working directories, and the program to launch. Before opening a session, kittpicc rewrites the session file from this config.

```toml
[[session]]
file = "my-project"        # matches my-project.kitty-session
name = "My Project"        # display name in the picker
cwd = "~/Projects/my-project"
program = "nvim"
args = ["main.py"]
```

Sessions without a TOML entry fall back to using the filename as the label.

## Session files

Session files live in `~/.config/kittpicc/sessions/` and use the [kitty session syntax](https://sw.kovidgoyal.net/kitty/overview/#startup-sessions).

### Preview hint

Add a comment at the top of a session file to control what `bat` previews in the picker:

```
# kittpicc-preview: ~/Projects/my-project/main.py
```

Without this hint, kittpicc infers the preview file from the first `nvim` launch line.

### Building a session interactively

Press `C-b` in the picker, type a name, and press `↵`. A blank kitty window opens with `F1` mapped to save the current layout. Set up your tabs, splits, and programs, then press `F1`. kittpicc detects the saved file, normalises paths, and updates `kittpicc.toml` automatically.

## Project structure

```
kittpicc/
├── install.sh
├── kittpicc.example.toml
├── kitty.conf.snippet
├── templates/
│   └── session.template
└── scripts/
    ├── kittpicc.sh              # main picker
    ├── kittpicc-list.sh         # fzf item list generator
    ├── kittpicc-preview.sh      # bat preview renderer
    ├── kittpicc-preview-toggle.sh
    ├── kittpicc-create-toggle.sh
    ├── kittpicc-build-toggle.sh
    ├── kittpicc-enter.sh
    ├── kittpicc-focus.sh
    ├── kittpicc-delete.sh
    ├── kittpicc-do-create.sh
    ├── kittpicc-do-build.sh
    └── kittpicc-config.sh       # kittpicc.toml reader/writer
```

## License

MIT
