# Ardia: the browser

Ardia (`com.ardia.browser`, a Chromium browser with a sidebar, `/Applications/Ardia.app`) is
the default browser: macOS's handler for http, https and HTML files, set once by hand
(`NSWorkspace.setDefaultApplication`, which the system confirms in a dialog; nothing in the
dotfiles sets it). Spaceman routes it to workspace 1. Its `ardia` CLI (a link in
`~/.local/bin` that Ardia itself makes, not a chezmoi target) drives the running browser and
edits its config; `ardia --skill` is the guide for agents.

- **Config**: `~/.config/ardia/config.json` and `themes/<name>.json`, which Ardia reads when
  they change and never writes, so they can be tracked. `home/dot_config/ardia/config.json`
  holds only the settings that differ from the defaults (`ardia config list` shows every key):
  `autoPictureInPicture` off, so a playing video does not pop out into a mini player when
  its tab goes to the background. Ardia did not pick the file up when it was first created
  while running (it loads it at launch); `ardia call settings.set -p 'values:={...}'` changes
  the running browser. There is no palette theme yet: add it under
  `home/dot_config/ardia/themes/` as a `.tmpl` of palette tokens when it is wanted. Check
  with `ardia config check`.
- **pick** lists Ardia's open tabs and bookmarks on alt+b (its `ardia` source, which asks
  the `ardia` command; no Automation permission).
- **Helium is still installed**, and only its theme (see [theme.md](theme.md)) still belongs to it. `he` and
  `ji login`, which drove Helium over remote debugging, are gone: don't add them back.
- Sign-ins do not come along by themselves: each browser encrypts its cookies with its own
  Keychain key. Ardia's import (app menu) has a "Cookies (stay signed in)" option for that.
