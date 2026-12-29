# Theme

The colour palette lives in **one file**: `home/.chezmoidata/colors.toml`. Every themed config
(Neovim `config/colors.lua`, the Rex theme `~/.config/rex/themes/Kanagawa Dragon`,
macbar (`~/.config/macbar/colors.toml`), pick (`~/.config/pick/themes/kanagawa-dragon.toml`), borders, yazi, bat, lazygit, fzf in `~/.config/fzf/fzfrc`, delta in `.gitconfig`, gowall, glow's style for Neovim's `<leader>mg` (`~/.config/nvim/glow/style.json`), the Claude Code themes, the pi theme, the Helium and Chrome themes) is a chezmoi template, `*.tmpl`, that references tokens like
`{{ .colors.bg1 }}`. chezmoi fills them in on `apply`.

- **To change a colour**, edit the token in `colors.toml` and run `chezmoi apply`. Don't edit
  hex values in the templates. If a config needs a colour that has no token, add a token with a
  short comment rather than writing a literal.
- **ARGB** for borders: `0xff{{ trimPrefix "#" .colors.bg4 }}`. Shell scripts
  that need `r;g;b` escapes convert the hex at runtime.
- **Preview** a rendered file with `chezmoi cat <target>`, e.g. `chezmoi cat ~/.config/yazi/theme.toml`.
  `chezmoi source-path <target>` returns the `.tmpl` file.
- **Reload.** `home/.chezmoiscripts/run_onchange_after_30-theme-reload.sh.tmpl` embeds a hash of `colors.toml`, so
  chezmoi runs it after any palette change. It rebuilds the bat cache, recolours
  borders, restarts macbar and imports the Rex theme again (Rex keeps its own copy; the import
  needs Remote Control on in Rex's Settings > General). Neovim, yazi and Claude Code need a restart; pi hot-reloads its theme file.
- **Helium** (the browser before Ardia, still installed) is themed by a Chromium theme extension,
  `home/dot_config/helium/theme/manifest.json.tmpl`, loaded once as an unpacked extension from
  `~/.config/helium/theme` (helium://extensions, Developer mode, Load unpacked). Chromium wants
  colours as `[r, g, b]`, so the template splits the hex tokens. Helium doesn't watch the
  folder, and themes are not listed on the extensions page: after a change, Load unpacked the
  folder again. Chromium compiles the theme into `Cached Theme.pak` in that folder and keeps
  using it, so `home/.chezmoiscripts/run_onchange_after_32-theme-helium.sh.tmpl` (hashing the palette and the
  manifest template) deletes it whenever either changes (and rebuilds `toolbar.png`, see below). It colours the tab strip, toolbar, address bar and new tab page; menus, the omnibox dropdown and dialogs keep
  Chromium's own dark colours, and only a fork could change those. Web pages are not themed.
  Helium ignores `omnibox_background` and derives the address bar from the `toolbar` colour
  (measured: #272727 for #0c0c0c, #2d2d2d for #161616, #313131 for #1c1c1c, #373737 for
  #242424). The separators between inactive tabs are the `toolbar` colour itself. The
  toolbar image (below) is what the toolbar actually shows, so the `toolbar` colour is free
  to set those two: `bg_popup`, a faint separator at the cost of a brighter address bar
  (a darker value dims the address bar but turns the separators black).
  The line between the toolbar and the page is that colour too, blended with about 23% of
  `toolbar_button_icon` (measured), so it cannot be hidden without dimming the icons.
  Left of the first tab, under the traffic lights, Helium shows the toolbar colour 6px higher
  than the tab strip, a visible step when the two differ. So `frame`, the toolbar image and
  the background tabs are all `bg_term`. The active tab is always painted like the toolbar, so its
  highlight is a toolbar image, `toolbar.png`, which the same run script builds with `magick`
  (it is not a chezmoi target). Chromium paints the tab and the toolbar with that image, one
  row per point, starting 16 points above the window's top (measured from screenshots), and
  the toolbar starts at point 31: so rows 0 to 46 are the highlight, `bg3`, which only the active tab
  shows, and the rest is `bg_term`. Change the highlight colour in that script.
- **Chrome** has the same kind of theme, `home/dot_config/chrome/theme/manifest.json.tmpl`,
  loaded from `~/.config/chrome/theme` (chrome://extensions, Developer mode, Load unpacked),
  with `home/.chezmoiscripts/run_onchange_after_31-theme-chrome.sh.tmpl` deleting its `Cached Theme.pak`. It is
  colours only, no toolbar image: the active tab and toolbar are `bg_popup` on a `bg1` tab
  strip. Not yet looked at in Chrome; the Helium measurements above do not carry over.
- **Exceptions, on purpose.** The Claude Code themes keep the original Kanagawa Dragon accent
  colours as literals (only their backgrounds and greys are tokens). The computers' pictures
  in barn's `hosts.toml` are images, with their own colours as literals. Vendored
  third-party themes (Catppuccin bat/yazi files, delta's `themes.gitconfig`) are not
  templated. Neovim's markdown browser preview (`<leader>mp`) looks like a recap page, not
  like the palette: `nvim/markdown-preview/markdown.css.tmpl` holds a copy of recap's own
  dark and light colours (from `~/code/recap/app/src/styles.css`; copy the two variable
  blocks again when they change there), recap's font (Inter, the two `.woff2` files beside
  it, which the template embeds because the plugin serves no other files) and its layout.
  It opens dark; the sun/moon button that shows with the pointer on the page's file name row
  switches that page to light. The Mermaid colours for that page are literals in
  `plugins/lang/markdown-preview.lua`; the diagrams drawn inside Neovim
  (`plugins/lang/mermaid.lua`) use the palette.
- **Another palette** is a drop-in replacement for `colors.toml` with the same token names,
  followed by `chezmoi apply`.
