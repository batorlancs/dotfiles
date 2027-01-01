# AGENTS.md

My macOS setup, managed by [chezmoi](https://chezmoi.io) in **copy mode**. This repository
(`~/dotfiles`) is the source and the files in `$HOME` are copies: an edit here does not reach
`$HOME` until `chezmoi apply`.

**It is public on GitHub**: every file, commit message and branch name that is pushed can be read
by anyone, for good. Read "Private values" before you add anything.

## Golden rule

Change config **in this repository**, then run `chezmoi apply`. Don't edit a dotfile in `$HOME`
(`~/.config/...`, `~/.zshrc`): the next apply overwrites it and it never reaches git. Touch a
file outside this repository only when chezmoi does not manage it, and if it should be tracked,
add it with `chezmoi add`.

## Layout

```
install                 sets up a new Mac
justfile                diff, status, apply, check
.githooks/              refuse a commit or push with something private in it
Brewfile                what the setup needs from Homebrew
docs/                   how each part works, one note per part
tools/                  commands that are built, one folder each with a ./run
home/                   mirrors $HOME; nothing outside it is deployed
  .chezmoidata/           values for templates: colors, tools, private
  .chezmoitemplates/      pieces that several templates share
  .chezmoiscripts/        what runs on `chezmoi apply`, in the order of the numbers
  dot_config/             ~/.config, one folder per app
  dot_agents/AGENTS.md    instructions every agent reads in every project
  dot_agents/skills/      skills for Claude Code and opencode, one markdown file each
  private_dot_local/bin/  commands that are one script
  private_Library/        LaunchAgents and the apps that keep config in ~/Library
```

Name prefixes in `home/`: `dot_` is a leading `.`, `executable_` adds +x, `private_` is mode
0700, `literal_` keeps the rest of the name as it is, and a `.tmpl` ending makes the file a
template. `home/dot_config/nvim/init.lua` becomes `~/.config/nvim/init.lua`.
`chezmoi source-path <target>` finds the source of a file, and `chezmoi target-path <source>`
the reverse.

## Where a new thing goes

- **A short name for a command:** `home/dot_config/zsh/aliases.zsh`.
- **Something that must change the current shell:** `home/dot_config/zsh/functions.zsh`.
- **A PATH entry or a tool's shell setup:** `home/dot_config/zsh/tools.zsh`, where the order
  matters.
- **A command that is one script:** `home/private_dot_local/bin/executable_<name>`. Add it to the
  list in `README.md`, and write a note in `docs/` when it needs explaining.
- **A command that is built and belongs to this setup:** `tools/<name>/` with a `./run` that
  builds and installs it, and a script in `home/.chezmoiscripts/` that calls it, like `11-barn`.
- **A program that is useful without this setup:** its own repository in `~/code/<name>`, with a
  `./run` and an entry in `home/.chezmoidata/tools.toml`. Only its config is kept here.
- **Something that runs in the background:**
  `home/private_Library/LaunchAgents/com.gergelybator.<name>.plist`, and a two-line
  `20-service-<name>` script in `home/.chezmoiscripts/`.
- **Config of an app:** `home/dot_config/<app>/`, and the `Brewfile` when the app is new.
- **A file that uses colours:** a `.tmpl` with `{{ .colors.<token> }}`. Update `docs/theme.md`, and
  the `30-theme-reload` script when the app can reload.
- **A value that is private:** `home/.chezmoidata/private.toml`, with a placeholder in
  `private.example.toml`.
- **A step that runs on apply:** `home/.chezmoiscripts/`, see "Apply scripts" below.
- **A program from Homebrew:** `Brewfile`.
- **A preference for every agent and project:** `home/dot_agents/AGENTS.md`, kept short.
- **A skill for Claude Code and opencode:** `home/dot_agents/skills/<name>/SKILL.md`, one markdown
  file that both read. Add it to the list in `docs/agents.md`.

A command starts as a script in `home/private_dot_local/bin/` and moves to its own repository
when it is useful without this setup.

## Workflow

1. **Look for drift.** `chezmoi status` is empty when `$HOME` matches the repository. A file
   that shows up was changed in `$HOME`, by me or by an app, and apply would overwrite it. Ask
   me before overwriting it, or take the change into the repository with
   `chezmoi re-add <target>`.
2. **Edit under `home/`**, not in `$HOME`.
3. **Check** with `just check`: every template renders, the shell scripts parse, the
   LaunchAgents are valid, and nothing private is in a file.
4. **Preview** with `chezmoi diff`. Only your changes should be in it.
5. **Apply** with `chezmoi apply`, or `chezmoi apply <target>` for one file. Never apply
   everything while status shows changes you did not make.
6. **Commit** with plain git, and only when I ask.

Track a new file with `chezmoi add <target>`. Stop tracking one with `chezmoi forget <target>`,
which keeps the file in `$HOME`. chezmoi does not delete a target whose source was removed:
delete the copy in `$HOME` by hand.

## Private values

Never write one of these in a tracked file, a file name, a commit message or a branch name:

- a password, token or key
- an address: email, IP, MAC, host name
- anything about work: company, project, repository, tickets, services, people

Put it in `home/.chezmoidata/private.toml`, which git ignores, and use it in a template as
`{{ .private.turul.ssh }}`. Give every key a placeholder in `private.example.toml`, so the
templates render without the private file. A file that holds a secret is not tracked at all:
opencode's `service.json` has a password, so don't add it back.

Git hooks in `.githooks/` refuse a commit or push that has something private in it
(`docs/private.md`). When one refuses:

- Fix the leak. Never use `--no-verify`, turn the hooks off or weaken the check to get past it.
- If it is a false alarm, tell me. Only I decide on an exception.
- If something private was already pushed, tell me at once. Deleting it in a new commit does not
  take it back.

The check only knows what it was told. A new private thing that is not in `private.toml` passes, so
read your own diff as a stranger would, and ask me when unsure.

## Apply scripts

`home/.chezmoiscripts/` holds what `chezmoi apply` runs after it has written the files. A
`run_onchange_` script runs again only when its rendered text changes, so a script that depends
on another file carries that file's hash in a comment. The number in the name is the order:

- `10` and `11` install my programs: the ones in `tools.toml`, then `tools/barn`.
- `20` loads one LaunchAgent each, through `.chezmoitemplates/launch-agent.sh`.
- `30` to `32` reload or rebuild themes after the palette changes.
- `40` sets what an app keeps outside a file.
- `50` links my skills into both Claude Code profiles.
- `51` connects the mail server to the personal Claude Code profile.

A script must be safe to run twice and must not stop the apply when a program is missing: it
says what is missing and exits 0.

## Files that apps rewrite

- `btop` rewrites `btop.conf` and `vim.pack` rewrites `nvim-pack-lock.json`: save their
  changes with `chezmoi re-add`.
- opencode writes `cli.json` with mode 0600, so its source is `private_cli.json`. Keep the
  prefix, or status shows a drift in the mode forever.
- Claude Code rewrites `settings.json`, so only its `permissions` are set from here, by
  `home/dot_claude-personal/modify_settings.json.tmpl`. Change a rule in that script;
  `chezmoi re-add` does not work on it.

## Read before changing

- **Rex** (panes, sessions, pickers, key bindings, lazygit popup): `docs/rex.md`
- **`wt`:** `docs/wt.md`, and `docs/rex.md` for the `rex do` actions it calls
- **Window layout, workspaces:** `docs/spaceman.md`
- **The browser:** `docs/browser.md`
- **The menu bar:** `docs/macbar.md`
- **The launcher, session art:** `docs/pick.md`
- **Claude Code, opencode, pi:** `docs/agents.md`
- **Colours**, any `*.tmpl` with `.colors`: `docs/theme.md`
- **The leak check, the git hooks:** `docs/private.md`
- **`barn`, `hosts.toml`, my other computers:** `tools/barn/README.md`
- **Neovim:** `home/dot_config/nvim/AGENTS.md`

Keep them current: a change to how something works changes its note in the same commit.

## Rules that always hold

- "The multiplexer", panes, splits, sessions and tabs mean **Rex**. herdr, tmux, Ghostty,
  sketchybar, Karabiner and the window-rules agent are gone: don't add config for them.
- **Never turn off or restart my computers**, and don't go around `barn`'s question to do it.
  Use `sleep` when one has to be out of the way.
- **Colours** come from `home/.chezmoidata/colors.toml`. Use a token, not a hex value.
- `pick` has cmd+space. Raycast stays installed for its app shortcuts until I say otherwise.
- `nav.lua` is also turul's whole Rex config: copy it there after a change (`docs/rex.md`).
