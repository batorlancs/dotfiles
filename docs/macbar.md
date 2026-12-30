# macbar: the menu bar

The bar is macbar, a SwiftUI menu bar of my own. It is **its own repository, `~/code/macbar`**,
not part of these dotfiles, and sketchybar is gone: don't add config for it. `~/code/macbar/run`
builds it, installs the binary as `~/.local/bin/macbar` and restarts it. The dotfiles hold only
what runs it:

- `home/private_Library/LaunchAgents/com.gergelybator.macbar.plist` starts it at login and
  keeps it alive; `home/.chezmoiscripts/run_onchange_after_20-service-macbar.sh.tmpl` loads
  the agent (and says to build it with its `./run` when the binary is missing). Logs go to `/tmp/macbar.log`.
- `home/dot_config/macbar/colors.toml.tmpl` is a copy of the palette, which macbar reads at
  startup; the theme reload script restarts macbar after a palette change.
- `home/dot_config/rex/art/` is the session art, which macbar draws before a session's name
  (see [pick.md](pick.md), which shows the same files).

Spaces and switching between apps are Spaceman's job, not macbar's: there are no numbered app
slots or window counts, and Karabiner is gone (caps lock → control is set in macOS's Modifier
Keys). Don't add them back. macbar only shows Spaceman's workspaces: at
the far left, before the agents, one dark capsule with the number of every workspace that
has a window. The one in front is a lighter segment that also shows the icons of its windows
(tiles in reading order, then floating ones); the rest are a grey number alone. The capsule
is what keeps them apart from the agents, so there is no divider between the two.
A click on a number runs `spaceman ctl switch`,
a click on an icon `spaceman ctl switch-target` for that window. It reads them from
`~/Library/Application Support/Spaceman/workspace-state.json`, which Spaceman replaces on
every switch and macbar watches. That file is Spaceman's own and not a documented format: if
the capsule is gone after a Spaceman update, the reader in macbar's `Data/Spaceman.swift`
is the place to look.

macbar needs Accessibility permission of its own (System Settings > Privacy & Security >
Accessibility > macbar) to read the title of Rex's window; macOS ties the grant to the
binary's code hash, so switch it off and on again after a rebuild.
