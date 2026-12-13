# Grand Line — Neovim Edition

A dark manga-inspired Neovim configuration with a One Piece dashboard, the **Thousand Sunny** file tree, the **WANTED** gallery, and the **Log Pose** statusline. It includes six dark palettes, Treesitter highlighting, LSP and completion through lazy.nvim.

![Grand Line dashboard](previews/dashboard.png)

[Editor](previews/editor.png) · [Focus Mode](previews/focus.png) · [Manga Mode](previews/manga.png) · [Search](previews/search.png) · [Русская инструкция](README.ru.md)

## Install

Requires **Neovim 0.13 or newer** and **Git** on Linux or macOS. An internet connection allows lazy.nvim to fetch the plugins on first launch. Optional tools include ripgrep for file and content search, ImageMagick for local image conversion and ANSI art, and a Nerd Font for icons. Kitty uses native PNG graphics. ANSI art and the text fallback also work without Kitty.

Unzip or clone this repository and open a terminal in its root. Run the installer for a separate Neovim profile.

```sh
sh ./install.sh
NVIM_APPNAME=grand-line nvim
```

The installer creates `${XDG_CONFIG_HOME:-$HOME/.config}/grand-line`. Your usual `nvim` command still starts your existing profile. Use `sh ./install.sh --default` to install as the default profile if the `nvim` configuration directory is available. If Windows is your main system, use these commands inside WSL.

Use `:Lazy` to inspect the installed plugins, or `:Lazy restore` to match the versions in `lazy-lock.json`. Mason can install the configured language servers when you open a file. To defer automatic language-server installation and choose servers in `:Mason` instead, start with `GRAND_LINE_MASON_AUTO=0 NVIM_APPNAME=grand-line nvim`. Extra Treesitter parsers require the `tree-sitter` CLI and a C compiler.

## Controls

| Key or command | Action |
| --- | --- |
| `:GrandLine` | Open the dashboard |
| `Ctrl-b` or `Space e` | Toggle Thousand Sunny |
| `Space g m` or `:Manga` | Toggle the WANTED poster |
| `[i` and `]i` | Previous and next illustration |
| `Space g i` or `:GrandLineMode` | Pick Grand Line, Focus, or Manga Mode |
| `Space g f` or `Space g v` | Toggle Focus or Manga Mode |
| `Space f f` or `Space f g` | Find files or search their contents |
| `Space g t` or `:GrandLineTheme` | Pick a palette |
| `Space g e` | Open the Engine Room terminal |
| `Space g ?` | Search keybindings |
| `:GrandLineIcons` | Switch between Nerd Font and plain symbols |

In the file tree, `Enter` opens files and folders, `h` collapses a folder, `.` toggles hidden files, and `r` refreshes Git markers. In the gallery, the arrow keys change illustrations and `q` closes the gallery. The dashboard also offers recent files, projects and session restore. Use `:GrandLineSave` to save a session explicitly.

## Art

The profile includes two fan illustrations and two panels from the cover so the dashboard and gallery work with the bundled images. Add PNG, JPEG or WebP files to `~/Pictures/Grand Line Manga/`, or point `GRAND_LINE_MANGA_DIR` at another folder. A local collection takes priority over the bundled art. PNG works directly in Kitty, and JPEG/WebP and the color-cell fallback use ImageMagick.

The optional `wanted.json` in the installed profile maps image filenames to `title`, `character`, `crew` and `bounty` text. Reload the gallery after editing it. The built-in Luffy card uses his published bounty. [Official character profile](https://one-piece.com/character/luffy/index.html)

Use `GRAND_LINE_RENDER=cells` to force the ANSI renderer or `GRAND_LINE_RENDER=ascii` for the text fallback. For plain symbols from startup, set `GRAND_LINE_PLAIN=1`. Run `:GrandLineRender` to see which renderer was selected.

The preview images are renders of terminal output with local artwork. One Piece is the source of the fan theme's characters and names.
