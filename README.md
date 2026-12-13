<div align="center">

# Yazi Config

My personal [Yazi](https://github.com/sxyazi/yazi) setup — Catppuccin Macchiato, rounded borders,
a git-aware header line and a few keyboard shortcuts that make daily browsing faster.

![Yazi running this config](assets/yazi.png)

</div>

- **Yazi:** 26.9.1
- **Flavor:** Catppuccin Macchiato
- **Layout:** fixed three-pane layout (`ratio = [1, 4, 3]`) with bordered panes
- **Hidden files:** always shown, natural sort, directories first

## Contents

| Path | Purpose |
| --- | --- |
| `init.lua` | Catppuccin palette, plugin setup for `full-border`, `fg`, `zoxide`, `session`, `yatline` and `yatline-githead` |
| `yazi.toml` | Manager layout/sorting and opener rules (folder, text, document, image, video, audio, fallback) |
| `keymap.toml` | Custom manager, input and completion keybindings |
| `theme.toml` | Selects the `catppuccin-macchiato` flavor |
| `package.toml` | Pinned plugin revisions managed with `ya pkg` |
| `flavors/catppuccin-macchiato.yazi/` | Flavor definition |
| `plugins/` | Vendored copies of the nine plugins this config uses, so it works without a first-run download |
| `assets/yazi.png` | Screenshot used in this README |

## Install

```bash
git clone git@github.com:dwilliam62/Yazi-Config.git ~/src/Yazi-Config && cd ~/src/Yazi-Config
./install.sh
```

`install.sh` installs Yazi when it is missing, copies the config to `~/.config/yazi`, and refreshes
the plugins with `ya pkg`. It handles Arch (pacman), Debian and Ubuntu (apt), Fedora (dnf, with the
`lihaohong/yazi` COPR when the repositories have no package) and Gentoo (GURU's `app-misc/yazi`),
falling back to the official release binary on anything else. An existing config is backed up to
`~/.config/yazi.bak-<timestamp>` first.

To link the checkout instead of copying it:

```bash
ln -sfn ~/src/Yazi-Config ~/.config/yazi
```

Plugins are vendored in `plugins/`, so no extra step is required. `install.sh` still runs
`ya pkg install` and `ya pkg upgrade` to restore the pinned revisions and pull newer ones.

### Requirements

- Yazi 26.9.1 or newer (the config uses `full-border`'s `set` option, available since 26.8.15)
- A Nerd Font for the icons and separators
- Optional helpers used by the keybindings and openers: `fd`, `ripgrep`, `fzf`, `bat`, `zoxide`,
  `wl-clipboard`, `nvim`, `lazygit`, `kitty`, `codium`, `nemo`, `mpv`, `qimgv`, `zathura`,
  `libreoffice`, `satty`, `krita`

## Plugins

### Installed

These nine plugins are vendored in `plugins/`; the ones installed with `ya pkg` are pinned to exact revisions in `package.toml`.

Two vendored plugins carry small fixes for Yazi 26: both called the removed `ya.mgr_emit`
(now `ya.emit`), and `fg` enters directory picks instead of opening them in nvim.

| Plugin | Source | What it does |
| --- | --- |
| `full-border` | yazi-rs/plugins | Full rounded border around the whole UI |
| `git` | yazi-rs/plugins | Shows git change status as a linemode column |
| `smart-filter` | yazi-rs/plugins | Filtering that auto-enters unique directories and opens files on submit |
| `compress` | KKV9/compress | Create archives from the selection (bound to `c a`) |
| `yatline` | imsi32/yatline | Custom header line and status line |
| `yatline-githead` | imsi32/yatline-githead | Git branch, commit, stash and change counts for `yatline` |
| `fg` | DreamMaoMao/fg.yazi | Fuzzy search of file contents or names with `fzf`, `rg` and `bat` previews |
| `searchjump` | DreamMaoMao/searchjump.yazi | flash.nvim-style labels for jumping to matches |
| `toggle-pane` | yazi-rs/plugins | Hide or show the preview pane (bound to `T`) |

`init.lua` sets `require("fg"):setup({ default_action = "nvim" })`, so a plain `plugin fg` opens the
selected match directly in nvim at the matching line. With `default_action = "menu"` it shows an
nvim / helix / jump picker instead, and `"jump"` reveals the file in yazi. `fzf` searches file
names and `rg` searches file contents with live ripgrep reloads.
Directory picks are entered instead of opened.

### searchjump

`s` enters searchjump mode, which behaves like `flash.nvim` over the file list: matching characters
are highlighted and every match gets a one-character label.

| Key | Action |
| --- | --- |
| Any character | Extend the search string |
| Label character | Jump to that match (capital labels need `Shift`) |
| `<Backspace>` | Delete the last search character |
| `<Enter>` | Jump to the first match |
| `<Space>` | Match against the plugin's built-in `search_patterns` |

Colors come from the Catppuccin palette in `init.lua`: green backgrounds for matches, mauve labels
and overlay1 for unmatched text. All visible panes are searched by default; set `only_current = true`
in `init.lua` to limit it to the active pane. To enter a directory when you jump onto it, use the
autocd variant in `keymap.toml`:

```toml
run = "plugin searchjump -- autocd"
```

### Built-in

| Plugin | Setup |
| --- | --- |
| `zoxide` | `update_db = true` — jump around with `zoxide` and keep its database fresh |
| `session` | `sync_yanked = true` — restore tabs on restart and share yanked state |

### `yatline`

- Header line: tabs on the left with the git head next to them; tab path, task workload and task
  states on the right.
- Status line: mode, hovered size and hovered name/count on the left; cursor position/percentage,
  file extension and permissions on the right.
- Background is transparent (`show_background = false`), tabs are 20 cells wide and use the
  inverse style with ``, `` separators.

## Colors

The palette is Catppuccin Macchiato, defined once at the top of `init.lua` and reused by both
`yatline` widgets.

| Name | Hex | Name | Hex |
| --- | --- | --- | --- |
| rosewater | `#f4dbd6` | text | `#cad3f5` |
| flamingo | `#f0c6c6` | subtext1 | `#b8c0e0` |
| pink | `#f5bde6` | subtext0 | `#a5adcb` |
| mauve | `#c6a0f6` | overlay2 | `#939ab7` |
| red | `#ed8796` | overlay1 | `#8087a2` |
| maroon | `#ee99a0` | overlay0 | `#6e738d` |
| peach | `#f5a97f` | surface2 | `#5b6078` |
| yellow | `#eed49f` | surface1 | `#494d64` |
| green | `#a6da95` | surface0 | `#363a4f` |
| teal | `#8bd5ca` | base | `#24273a` |
| sky | `#91d7e3` | mantle | `#1e2030` |
| sapphire | `#7dc4e4` | crust | `#181926` |
| blue | `#8aadf4` | lavender | `#b7bdf8` |

How the colors are used:

| Element | Color |
| --- | --- |
| Mode block (normal / select / un-set) | blue `#8aadf4` / mauve `#c6a0f6` / red `#ed8796` |
| Section B (surface) | surface0 background, text foreground |
| Section C (base) | base background, text foreground |
| Permissions: type / read / write / execute / setuid | green / yellow / red / sky / lavender |
| Selected / copied / cut counters | yellow  / green  / red  |
| Total / success / failure / found / processed counters | yellow  / green  / red  / blue  / green  |
| Git head: prefix and branch | pink `#f5bde6` |
| Git head: commit / stashes / state | mauve / teal / lavender |
| Git head: staged / unstaged / untracked | green / yellow / pink |

### Icons

| Icon | Meaning |
| --- | --- |
|  /  | Open / close section separator |
|  /  | Inverse separator |
|  /  | Part separator |
|  | Selected files |
|  | Copied files |
|  | Cut files |
|  | Total files |
|  /  | Succeeded / failed tasks |
|  | Filter results |
|  | Processed items |
|  | Git branch |
|  | Latest commit |
|  | Stashes |
|  | Repository state |
|  /  /  | Staged / unstaged / untracked |

## Keybindings

### Manager — added

| Keys | Action |
| --- | --- |
| `<C-s>` | Open a shell in the current directory (blocking, with confirmation) |
| `c a` | Archive the selected files (`compress`) |
| `<C-u>` / `<C-d>` | Scroll the preview up / down by 5 units |
| `K` / `J` | Move the cursor half a page up / down |
| `<A-k>` / `<A-j>` | Move the cursor 5 rows up / down |
| `f g` | Find files by content (fuzzy match) |
| `f G` | Find files by content with ripgrep |
| `f n` | Find files by name with fzf |
| `f f` | Filter the current directory (`filter --smart`) |
| `f F` | Smart filter (`smart-filter`) |
| `s` | Search-jump mode |
| `S` | Search file names with `fd` |
| `T` | Hide or show the preview pane |
| `y` | Yank the selection and copy `file://` URIs to the clipboard |
| `A` | Create a directory |

The search bindings all start with `f`, which is a chord leader: pressing it on its own only shows
the available continuations. `f g` fuzzy-matches file contents and opens the pick in nvim at the
matching line, `f G` runs the same search through live `rg` reloads, and `f n` lists filenames with
`fzf` and reveals the pick in yazi. `f f` and `f F` filter the listing instead of searching it.

### Manager — overridden

| Keys | Action |
| --- | --- |
| `e` | Open the selected files |
| `E` | Open the selected files interactively |

### Navigation

| Keys | Goes to |
| --- | --- |
| `g n` | `~/.config/nvim/` |
| `g v` | `~/videos/` |
| `g p` | `~/pictures/` |
| `g s` | `~/pictures/screenshots/` |
| `g D` | `~/documents/` |
| `g o` | `~/documents/obsidian-vaults` |
| `g e` | `~/dev/` |

### Input and completion

| Context | Keys | Action |
| --- | --- | --- |
| Input | `<Esc>` | Close the input |
| Completion | `<C-k>` / `<C-j>` | Move the selection up / down |

## Openers

| Kind | Applications (in order) |
| --- | --- |
| Folder | `nemo` in a floating Hyprland window, `nvim`, detached `kitty nvim`, `lazygit`, `codium`, `kitty`, `xdg-open` |
| Text | `$EDITOR`, `nvim`, detached `kitty nvim`, `codium`, `xdg-open` |
| Document | `xdg-open`, `zathura`, `libreoffice` |
| Image | `xdg-open`, `qimgv`, `krita`, `satty` |
| Video / audio | `xdg-open`, `mpv` |
| Archive | No `archive` opener is defined, so the archive MIME rules fall through to `fallback` (`xdg-open`) |
| Fallback | `xdg-open` |

## License

AGPL-3.0 — see [LICENSE](LICENSE).
