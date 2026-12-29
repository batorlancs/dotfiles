# Spaceman: windows and workspaces

Spaceman (anomalyco's tiling window manager, Spaceman.app with a `spaceman` CLI; not the
menu bar Spaces viewer of the same name) places the windows. The window-rules agent that
used to maximize new windows is gone: don't add it back. A window alone on a workspace is
already full page.

- **Config**: `home/private_Library/private_Application Support/private_Spaceman/config.toml`
  (`~/Library/Application Support/Spaceman/config.toml`). Spaceman reloads it live; check a
  change with `spaceman config-check <path>` and `spaceman rules list`.
- **Layout**: one app per workspace, full page, on Spaceman's own workspaces (alt+1 to alt+0,
  alt+shift+number moves a window): 1 the browser (Ardia, and Helium when it is open), the one place for a split; 2 Rex, alone (its
  panes are Rex's job); 3 Teams (every window) and mail (Outlook, Mail) together, each
  window full page; 4 and up are free. 1Password and Cisco Secure Client float.
- **Fullscreen Layout on 3**: what makes Teams and mail both full page is Spaceman's
  Fullscreen Layout (every window of the workspace full page, one in front, alt+tab goes
  between them; `spaceman ctl fullscreen` toggles it). Spaceman has no setting for it: it
  is a toggle on the workspace in front, kept in `workspace-state.json`, and dropped when
  the workspace's last window closes. So `spaceman-fullscreen`
  (`home/private_dot_local/bin/executable_spaceman-fullscreen`, Python on kqueue, no
  polling) watches that file and sends the toggle once each time workspace 3 has windows
  again and is in front with the focus on it. Turning the mode off by hand holds until
  the workspace is empty again. `home/private_Library/LaunchAgents/com.gergelybator.spaceman-fullscreen.plist`
  keeps it running, and its arguments are the workspaces (add a number there for another
  one); `home/.chezmoiscripts/run_onchange_after_20-service-spaceman-fullscreen.sh.tmpl` reloads it when the plist or
  the script changes. Logs go to `/tmp/spaceman-fullscreen.log`. It only sends that one
  Spaceman command and never moves a window itself. If Spaceman gets a setting for this,
  remove the three files and use the setting.
- **Keys**: Spaceman's defaults on alt, with three changes in `[shortcuts.bindings]`: alt+tab
  and alt+shift+tab go through the windows of the workspace (`focus next`/`prev`: tiles,
  then floats, wrapping), and the previous workspace, alt+tab by default, is on alt+`.
  alt+/ is the default that turns a split from side by side to stacked.
- **Rules** are `route` rules by bundle id, first match wins, and they place only new
  windows: move one that is already open with `spaceman ctl move-app <bundle id> <workspace>`.
- **App shortcuts** stay in Raycast. Spaceman has no focus-app command; going to an app
  from outside switches to the workspace it is on.
- `spaceman rules add` and `spaceman config` write the same file, so after using them (or
  Spaceman's settings window, if status shows the file) run `chezmoi re-add`.
