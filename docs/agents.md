# Coding agents: Claude Code, opencode, pi

## Claude Code

Claude Code runs under two config folders, `~/.claude-personal` and `~/.claude-work`, tracked
as `home/dot_claude-personal/` and `home/dot_claude-work/`. Bare `claude` is disabled in
`home/dot_config/zsh/functions.zsh`: the `claudep` and `claudew` aliases pick a profile, and
both go through one `claude()` wrapper.

What is tracked for each profile:

- `keybindings.json`.
- `themes/kanagawa-dragon.json.tmpl`, from the palette (`docs/theme.md`).
- For the personal profile, the `permissions` of `settings.json`. Claude Code writes the rest
  of that file itself (model, plugins, auto mode), so the file is not tracked whole:
  `modify_settings.json.tmpl` is a script that gets the current file from chezmoi and sets only
  `permissions`. Change a rule in the script. The allow rules let Claude read Jira through `ji`
  and reach turul without a question. The deny rules block the plain `jira` CLI and curl, wget
  and web fetches to the Jira host, so Claude cannot go around `ji`.

The work profile's `settings.json` is not tracked and has no rules of its own.

## opencode

`home/dot_config/opencode/` has `opencode.json.tmpl` (the Ollama models on turul), `tui.json`,
`private_cli.json` (opencode writes it with mode 0600, hence the prefix) and two agents in
`agent/` that explain terminal commands. `service.json` holds a password and is not tracked.

## pi

Only its theme, `home/dot_pi/agent/themes/kanagawa-dragon.json.tmpl`.

## `ji`, the Jira CLI

`ji` is the CLI of `jira-cli-bridge`, its own repository.
`home/.chezmoiscripts/run_onchange_after_10-tools.sh.tmpl` installs it from its checkout with
`uv tool install --editable`, so `ji` follows the checkout; the folder is a private value. It
talks to Jira with my personal access token from the macOS Keychain (entry
`mcp-atlassian-jira`, stored with `ji token`). An agent never handles the token.

## Not in this repository

These work on this Mac but a new one does not get them from here:

- **Slash commands and skills.** The `x` plugin for Claude Code (`~/.config/claude-plugins/x`,
  used as `/x:<name>`) and the same commands for opencode (`~/.config/opencode/command/`). The
  `claude()` wrapper passes the plugin when its folder is there. Their source is in the old
  repository, `dotfiles-old`, until I decide how they are kept.
- **The `ccmux` hooks** in both profiles (`hooks/ccmux-*.sh` and the `hooks` of
  `settings.json`): `ccmux` installs them itself.
- **opencode's `plugins/atuin.ts`**: `atuin setup --only --agent-history` installs it.
- **opencode's own skills** in `~/.config/opencode/skills/`.
