# pick: the launcher

The launcher is pick, a SwiftUI picker of my own on cmd+space, in a Liquid Glass panel:
applications, the clipboard history (alt+v), the Rex agents (alt+a), the Rex sessions as a
tree of projects and worktrees (alt+space; Tab on one shows its tabs and panes), the tabs of
every Rex session under their project and worktree (alt+t; both lists read the projects from
`rex/sessions.lua`'s `session_tree`), Ardia's open tabs and bookmarks (alt+b), Spaceman's windows and
commands, System Settings panes, system commands, screenshots, a calculator, Tohu's accents
and its own themes. It is **its own repository, `~/code/pick`** (`batorlancs/pick` on GitHub), not part of these dotfiles;
its README describes the sources, the ranking, the theme format, the permissions and how to
write a source in Swift or as a script, and its own `AGENTS.md` says how to work on it
(read that before changing pick). `~/code/pick/run` builds it, installs the binary as
`~/.local/bin/pick`, signs it and restarts it. The dotfiles hold only what runs and
configures it:

- `home/private_Library/LaunchAgents/com.gergelybator.pick.plist` starts it at login and
  keeps it alive; `home/.chezmoiscripts/run_onchange_after_20-service-pick.sh.tmpl` loads
  the agent (and says to build it with its `./run` when the binary is missing). Logs go to `/tmp/pick.log`.
- `home/dot_config/pick/config.toml` has the hotkeys: `toggle`, a source's name to open
  that source directly, an item's id (`"tohu:accents"`) to run it without showing the
  picker, and under `[apps]` keys that open or go to an application. pick reads it again
  when it changes.
- `home/dot_config/pick/themes/kanagawa-dragon.toml.tmpl` is pick's default theme from the
  palette: glass tinted with `bg4`, the action menu darkened with `bg0`, overlays and the quiet text as the `text` colour at an opacity. pick
  watches the folder, so a palette change shows right after `chezmoi apply` with no restart.
  Other themes are built into pick (`macos` is clear glass in the system's own colours);
  the one in use is kept in `~/.local/state/pick/theme` (set from Pick › Switch Theme or
  `pick theme <name>`), on purpose not in the config, so choosing one is not drift.
- `home/dot_config/rex/art/<name>.art` is the session art: a picture of sixteen by sixteen
  pixels for a Rex session, by the session's name (a worktree's session has its project's),
  which pick shows as the session's icon and macbar before its name. A file is sixteen lines
  of sixteen letters, each a colour of the palette (`k m s w` from dark to light, `r o y g a b
  v p`, a capital for a darker shade, `.` for nothing; pick's README › Session art). A session
  without a file gets its two letters in a colour that its name picks, so a file is only for
  one worth a picture. Both watch the folder: `chezmoi apply ~/.config/rex/art` shows a new
  one at once, and `pick art` draws them in a terminal. Rex itself does not read the folder.
  pick's theme names the colours (the last lines of its `[colors]`), macbar takes them from
  its copy of the palette.
- Script extensions go in `~/.config/pick/extensions/` (one executable per source, which
  prints its list as JSON). There are none yet; track one with `chezmoi add` when it is
  worth keeping.

Not tracked: what it has learned (`~/.local/state/pick/rank.db`), the clipboard history
(`clipboard.db` and the `clipboard/` folder beside it), and the signing certificate
`pick-dev` in the login keychain (`~/code/pick/setup-signing` creates it on a new machine).
The certificate is what lets the Accessibility permission survive a rebuild; pasting and
Tohu's accents need that permission (System Settings › Privacy & Security › Accessibility).

pick has cmd+space (Spotlight's own shortcut is turned off in System Settings). Raycast is
still installed and running for its app shortcuts, and its own hotkey is still set to
cmd+space in its settings, which pick takes over while both run. Don't remove Raycast until
I say so.
