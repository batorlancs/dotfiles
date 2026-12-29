# Agent Notes for Neovim Config

This directory is the complete Neovim config, managed by chezmoi (copy mode, not
symlinks). Edit the source in `~/dotfiles/home/dot_config/nvim`, then run `chezmoi apply`
to update `~/.config/nvim`. If you edit `~/.config/nvim` directly instead, bring it
back with `chezmoi re-add`. After `:PackUpdate`, run
`chezmoi re-add ~/.config/nvim/nvim-pack-lock.json`. Don't look elsewhere for config files.
Target: Neovim 0.12+ (uses `vim._core.ui2`, `vim.lsp.config`, `client:supports_method`).

## Layout

```
init.lua                 leader keys, then requires config.* in order
lua/config/
  options.lua            vim.o settings, clipboard, ui2 cmdline/message highlights
  keymaps.lua            general (non-plugin) keymaps, grouped by section
  autocmds.lua           treesitter start, yank highlight, JSX tag delimiters, autoread/checktime
  commands.lua           :W :Q :Wq :Wqa typo commands, :lspinfo abbreviation
  util.lua               helpers used by keymaps (file delete/rename, copy path, zoom, scroll)
  colors.lua             shared catppuccin-mocha palette (used by themes, snacks, pretty-hover)
  dashboard.lua          start screen: the wave above a menu for the current repo (used by plugins/ui/snacks.lua)
  dashboard_art.lua      the wave: braille rows and each cell's colour (generated data)
  tabline.lua            tabline: one label per tab page, shown from two tabs up (loaded after pack)
  pack.lua               vim.pack build hooks, :Pack* commands, loads every plugins/<category>/*.lua
lua/plugins/<category>/  one plugin per file: `vim.pack.add{}` + setup + keymaps (see index below)
queries/{javascript,tsx}/highlights.scm   treesitter query extensions (JSX tag priority)
glow/style.json          glow's colours for `<leader>mg` (a glamour style, from the palette)
nvim-pack-lock.json      vim.pack lockfile (pinned revisions; commit it, never hand-edit)
```

Load order: `options` → `keymaps` → `autocmds` → `commands` → `pack` (plugins) → `tabline`.
Plugin files load in order `ui/themes.lua` first, then categories ui → editor → lsp → git → ai → lang,
alphabetically within each. Everything loads at startup (vim.pack has no lazy loading);
exceptions are deferred by hand (dap is configured on the first debug key).
Plugin files can therefore override general keymaps (e.g. pane-nav owns `<C-h/j/k/l>`).

## Conventions

- **New plugin** → new file in the matching `lua/plugins/<category>/`, named after the plugin:
  `vim.pack.add { 'https://github.com/owner/repo' }`, then `require('x').setup {...}` and keymaps.
  Set `vim.g.*` options a plugin reads at load time *before* `vim.pack.add`. Dependencies go in
  the same `add` call, listed first (re-adding a plugin another file added is a no-op, but the
  `src`/`version` must match). It's picked up automatically; a new category must be added to
  `categories` in `config/pack.lua`. Build steps (make, yarn, :TSUpdate) go in `builds` there.
- **Remove a plugin** → delete its file, restart, `:PackClean`.
- **Plugin keymaps** live in that plugin's file (plain `vim.keymap.set`).
  **General keymaps** go in `config/keymaps.lua` under the right `[[ section ]]`; put any
  non-trivial function in `config/util.lua` so the keymap file stays a flat list.
- **New `<leader>` prefix** → register the group in `plugins/ui/which-key.lua` *and* add it
  to the keymap table below.
- **Colors** → reuse/extend `config/colors.lua`; catppuccin overrides are in `plugins/ui/themes.lua`.
- Each plugin file starts with a one-line comment: what it is + its keymaps.
- Format with stylua (`.stylua.toml`; binary at `~/.local/share/nvim/mason/bin/stylua`).

## Plugin index

| Category | File | Plugin | Purpose |
|---|---|---|---|
| ui | `themes.lua` | catppuccin (+ tokyonight, github, koda, gruvbox(-material), vscode, everforest) | colorschemes; catppuccin is active |
| ui | `snacks.lua` | folke/snacks.nvim | picker, dashboard, notifier, indent guides, lazygit, bufdelete, images (math and pictures drawn in markdown, placements for `mermaid.lua`; Rex is declared Ghostty for it) |
| ui | `mini.lua` | echasnovski/mini.nvim | ai textobjects, surround, statusline, cmdline, diff (git changes as coloured line numbers) |
| ui | `incline.lua` | b0o/incline.nvim | floating file name + `[+]` in each window's top right (global statusline) |
| ui | `tiny-cmdline.lua` | rachartier/tiny-cmdline.nvim | floating centered `:` cmdline (ui2, `cmdheight=0`) |
| ui | `which-key.lua` | folke/which-key.nvim | key hints + `<leader>` group registry |
| ui | `tiny-inline-diagnostic.lua` | rachartier/tiny-inline-diagnostic.nvim | inline diagnostics |
| ui | `pretty-hover.lua` | Fildo7525/pretty_hover | `K` hover float |
| ui | `todo-comments.lua` | folke/todo-comments.nvim | highlight TODO/NOTE |
| ui | `colorizer.lua` | norcalli/nvim-colorizer.lua | inline color previews |
| editor | `treesitter.lua` | nvim-treesitter | parser install (highlight start is in `config/autocmds.lua`) |
| editor | `oil.lua` | stevearc/oil.nvim | directory buffers, default file explorer |
| editor | `yazi.lua.disabled` | mikavilpas/yazi.nvim | yazi float, disabled (rename back to `.lua` to re-enable) |
| editor | `flash.lua` | folke/flash.nvim | jump motions (replaces `f`) |
| editor | `pane-nav.lua` | (none) | split/Rex pane navigation |
| editor | `autopairs.lua` | windwp/nvim-autopairs | auto-close pairs |
| editor | `ts-autotag.lua` | windwp/nvim-ts-autotag | auto close/rename tags |
| editor | `guess-indent.lua`, `sleuth.lua` | guess-indent.nvim, vim-sleuth | indent detection |
| lsp | `lspconfig.lua` | nvim-lspconfig + mason + fidget | servers: ty, rust_analyzer, ts_ls, lua_ls, just; diagnostics config |
| lsp | `blink-cmp.lua` | saghen/blink.cmp + LuaSnip | completion |
| lsp | `conform.lua` | stevearc/conform.nvim | format on save (biome, stylua, ruff, gofmt, rustfmt, prettier) |
| lsp | `lint.lua` | mfussenegger/nvim-lint | markdownlint (global rules: `~/dotfiles/home/dot_config/markdownlint/config`; a repo's `.markdownlint.*` overrides them) |
| lsp | `lazydev.lua` | folke/lazydev.nvim | Lua LSP for nvim APIs |
| lsp | `better-type-hover.lua` | better-type-hover | TS type hovers |
| lsp | `dap.lua` | nvim-dap + dap-ui + dap-go | debugging (Go/delve) |
| git | `gitsigns.lua` | lewis6991/gitsigns.nvim | hunk actions + blame (no signs; mini.diff colours the line numbers) |
| git | `oil-git.lua` | malewicz1337/oil-git.nvim | git status colours and symbols in oil listings |
| git | `codediff.lua` | esmuellert/codediff.nvim | live diff review workspace: explorer + side-by-side diff, staging, history, PRs (`:CodeDiff`) |
| ai | `copilot.lua` | github/copilot.vim | inline suggestions |
| ai | `opencode.lua` | NickvanDyke/opencode.nvim | send context to opencode |
| lang | `markview.lua` | OXY2DEV/markview.nvim | in-buffer markdown render; snacks images show only while it renders |
| lang | `mermaid.lua` | (none) | while markview renders, a ```mermaid block is only its diagram (mmdc from brew's mermaid-cli, placed with snacks.image), sized by its line count, code under the cursor; its own Mermaid colours, the palette's greys; wraps markview's `code_block` renderer and snacks' `_render` of its placements |
| lang | `tables.lua` | (none) | while markview renders a buffer whose lines wrap, a table too wide for the window is drawn too, its cells wrapped to the window's width (markview draws a table only when every row fits on one screen line and leaves a wider one raw); each row's text is concealed and the row painted over the screen lines it already takes, so scrolling and the cursor go through it as through text; wraps markview's `table` renderer and `renderer.render`, and renders again when the window's width or wrapping changes |
| lang | `markdown-preview.lua` | iamcco/markdown-preview.nvim | live browser preview with Mermaid (`<leader>mp`); its build hook in `config/pack.lua` swaps the bundled Mermaid 10.2.3 for a pinned newer one, the page looks like a recap page (`~/code/recap`): its colours, the Inter font and layout in `markdown-preview/markdown.css.tmpl` and `highlight.css`, its Mermaid colours in `maid`; dark, and light from the sun/moon button on the page's file name row |
| lang | `img-clip.lua` | HakonHarnes/img-clip.nvim | paste images |
| lang | `uv.lua` | benomahony/uv.nvim | Python uv |

## Keymaps

Leader is `<Space>`. Every keymap has a `desc`, so `<leader>sk` (keymap picker) or
which-key will find it at runtime; this table says **where it's defined**.

### `<leader>` groups

| Prefix | Group | Keys | Defined in |
|---|---|---|---|
| `<leader>a` | AI | `ac` copy `@git/path[:lines]`, `ap` copy `@path[:lines]` (n/x) | `config/keymaps.lua` |
| `<leader>b` | Buffer | `bd` delete, `bo` delete others, `ba` delete all | `plugins/ui/snacks.lua` |
| `<leader>d` | Diagnostics | `de` enable, `dd` disable, `dt` toggle inline diagnostics | `plugins/ui/tiny-inline-diagnostic.lua` |
| `<leader>f` | File | `fd` delete file, `fr` rename file | `config/keymaps.lua` |
| `<leader>g` | Git | `gg` lazygit | `plugins/ui/snacks.lua` |
| | | `ge` oil float at git root | `plugins/editor/oil.lua` |
| | | `go` toggle mini.diff overlay | `plugins/ui/mini.lua` |
| | | `gB` blame line, `gh{s,r,S,R,p}` hunk stage/reset/preview, `gt{b,D}` toggle blame/deleted | `plugins/git/gitsigns.lua` |
| | | `gd` review working tree, `gm` since main merge-base, `gs` staged, `gf` current file vs HEAD, `gl` history | `plugins/git/codediff.lua` |
| `<leader>m` | Markdown | `mt` markview toggle, `ms` markview split | `plugins/lang/markview.lua` |
| | | `mp` browser preview toggle (Mermaid; tab closes on leaving the buffer or quitting) | `plugins/lang/markdown-preview.lua` |
| | | `mw` toggle wrap (markdown buffers only) | `config/keymaps.lua` |
| | | `mc` the code block under the cursor in a float without wrap, edits go back on close (markdown buffers only) | `config/keymaps.lua`, `config/util.lua` |
| | | `mg` the buffer drawn by glow in the same window, in a terminal buffer (`q` or `mg` goes back); paragraphs are put on one line first, because glow keeps their line breaks; colours in `glow/style.json` (markdown buffers only) | `config/keymaps.lua`, `config/util.lua` |
| `<leader>o` | Opencode | `oa` ask @this, `ob` @buffer, `od` @diagnostics, `oo` actions (n/x) | `plugins/ai/opencode.lua` |
| `<leader>s` | Search | `sb` lines, `sB` grep buffers, `sg` grep, `sw` word, `s"` registers, `s/` search hist, `sc` cmd hist, `sC` commands, `sd`/`sD` diagnostics, `sk` keymaps, `sn` notifications, `sq` quickfix, `sR` resume, `ss`/`sS` LSP symbols, `su` undo | `plugins/ui/snacks.lua` |
| `<leader>w` | Windows | `wd` close window | `config/keymaps.lua` |
| `<leader>x` | Extras | `xc` colorscheme picker | `plugins/ui/snacks.lua` |
| | | `xh` toggle inlay hints (LSP buffers) | `plugins/lsp/lspconfig.lua` |

### Single `<leader>` keys

| Key | Action | Defined in |
|---|---|---|
| `<leader><space>` / `,` / `/` | find files (incl. hidden) / buffers / git files | `plugins/ui/snacks.lua` |
| `<leader>t` | Snacks explorer | `plugins/ui/snacks.lua` |
| `<leader>e` / `E` | oil float with preview: at file / at project root | `plugins/editor/oil.lua` |
| `<leader>-` / `\|` | split horizontal / vertical | `config/keymaps.lua` |
| `<leader>z` | toggle window zoom | `config/keymaps.lua` |
| `<leader>c` | LSP code action | `config/keymaps.lua` |
| `<leader>i` | format buffer | `plugins/lsp/conform.lua` |
| `<leader>p` | paste image | `plugins/lang/img-clip.lua` |
| `<leader>q` / `Q` | toggle / conditional breakpoint | `plugins/lsp/dap.lua` |
| `<leader><CR>` | flash treesitter select | `plugins/editor/flash.lua` |

### Non-leader keys

| Keys | Action | Defined in |
|---|---|---|
| `gd` `gD` `gr` `gI` `gy` `gai` `gao` | LSP goto/references/calls (pickers) | `plugins/ui/snacks.lua` |
| `grn` `gra` `grD`, `K` | rename, code action, declaration; hover | `plugins/lsp/lspconfig.lua`, `plugins/ui/pretty-hover.lua` |
| `go{motion}` / `goo` | add range / line to opencode | `plugins/ai/opencode.lua` |
| `]c` / `[c` | next / prev git hunk | `plugins/git/gitsigns.lua` |
| `f` (n/x/o), `<C-s>` (cmdline) | flash jump, toggle flash in search | `plugins/editor/flash.lua` |
| `-` | oil: parent directory | `plugins/editor/oil.lua` |
| `<C-h/j/k/l>`, `<C-arrows>`, `<C-\>` | move between splits / Rex panes | `plugins/editor/pane-nav.lua` |
| `te` / `tw`, `<Tab>` / `<S-Tab>` | this file in a new tab / close tab, next / previous tab | `config/keymaps.lua` |
| `<C-d>` / `<C-u>` | half-page scroll, centered | `config/keymaps.lua` |
| `<Esc>` / `<Esc><Esc>` (terminal) | clear search highlight / exit terminal mode | `config/keymaps.lua` |
| `<C-l>` (insert) | accept Copilot | `plugins/ai/copilot.lua` |
| `<F5>` `<F1>` `<F2>` `<F3>` `<F7>` | dap continue / into / over / out / ui | `plugins/lsp/dap.lua` |

## Known overlaps / cleanup candidates

Left as-is on purpose (behaviour unchanged); decide before changing:

- `<leader>c` (code action) duplicates `gra`.
- `guess-indent` and `vim-sleuth` both detect indentation.
- Only catppuccin is used, but every theme in `themes.lua` is installed and loaded at startup.
- `guess-indent` never has `setup()` called (it wasn't under lazy.nvim either), so only `:GuessIndent` works.
- `MiniStatusline*` highlights are set both in `themes.lua` (catppuccin custom_highlights) and `mini.lua`.
- `vim.diagnostic.config { virtual_text = false }` is set in both `lspconfig.lua` and `tiny-inline-diagnostic.lua`.
- Loose single-key leader maps (`<leader>p`, `<leader>q/Q`, `<leader>i`, `<leader>c`) could move into groups
  (e.g. debug → `<leader>D*`, format/code action → a code group).

## Debugging

- `:PackStatus` installed plugins/revisions, `:PackUpdate [names]` update (`:w` apply, `:q` discard); `:checkhealth` (`:lspinfo` → `:checkhealth vim.lsp`); `:ConformInfo`.
- `<leader>sk` searches all keymaps by description; `:verbose map <lhs>` shows where one was set.
- Headless smoke test: `nvim --headless +'lua vim.defer_fn(function() print(vim.fn.execute("messages")) vim.cmd"qa!" end, 2000)'`
