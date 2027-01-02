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

`terminal-results` under `experimental` in `cli.json` makes opencode tell Rex when a session is
done or failed (OSC 7501). It is off by default, and without it macbar and roka only ever see
working, blocked and idle. One that finishes in the focused pane goes straight to idle.

**Claude in opencode** goes through its built-in Claude Agent provider, which runs the installed
`claude` with the login of a profile, so no token is copied into opencode. The provider uses
`~/.claude-personal`, and the `work-*` models (`claude-agent/work-opus`) use `~/.claude-work`.
The two folders are never one `configDir` list: opencode would move a chat to the other account
at a usage limit. When a login has expired, sign in with `claudep auth login` or
`claudew auth login`. Settings, hooks and permissions of the profiles do not apply in opencode.

## pi

Only its theme, `home/dot_pi/agent/themes/kanagawa-dragon.json.tmpl`.

## Global instructions

`home/dot_agents/AGENTS.md` is what every agent reads in every session and every project: my
preferences, such as how to commit. It is deployed to `~/.agents/AGENTS.md` and linked to where
each tool looks: `CLAUDE.md` in both Claude Code profiles and `~/.config/opencode/AGENTS.md`.
Keep it short, since it is always loaded. What matters only for some tasks is a skill, and what
must never happen is a permission.

## Skills

My own skills are written once and Claude Code and opencode read the same files, under the
same names. A skill is one markdown file, `home/dot_agents/skills/<name>/SKILL.md`: a
frontmatter with `name` and `description`, then the instructions. It is never a `.tmpl`
and has no other files beside it. There is no plugin, no slash command file and no shared prompt
template.

They are deployed once, to `~/.agents/skills/<name>/`:

- **opencode** reads that folder itself, so `opencode.json` says nothing about skills.
- **Claude Code** reads only the `skills` folder of the profile it runs under.
  `home/.chezmoiscripts/run_onchange_after_50-skills.sh.tmpl` links every skill into
  `~/.claude-personal/skills/` and `~/.claude-work/skills/`, and removes the link of a skill
  that is gone. It runs again when a skill is added or removed.

In both I start one the same way: I ask for it ("make a recap") and the model loads the skill.
Claude Code also has `/<name>` (`/barn`), and opencode `@<name>`.

Rules for writing one:

- **Short.** Only what I want and what the agent cannot find out itself: no steps, no command
  lists, no report templates. It knows git and can read `--help`.
- **Nothing private.** A skill that needs a private value belongs to one project, so it lives in
  that project's repository, in `.agents/skills/` (opencode reads it there; Claude Code needs
  `.claude/skills` linked to it). The skills for Jira, merge requests and `cs` are in the work
  repository.
- **Markdown only.** No `` !`command` `` lines and no `$ARGUMENTS`: Claude Code fills those in
  and opencode does not. The skill tells the agent which commands to run, and does
  not refer to my text by a variable (Claude Code adds it after the skill).
- **Keep what it loads small.** A skill asks for a summary (`git status --short`,
  `git diff --stat`) and a full diff only of a file the agent does not know. It never prints
  a whole diff up front.
- **A tool explains itself.** The `recap` skill starts with `recap guide`, so its commands and
  format are written down once, in the tool.
- `description` decides when the model picks a skill up on its own.
  `allowed-tools` and `argument-hint` are for Claude Code only; opencode ignores them.
- A new skill appears after `chezmoi apply` and a new session. After renaming or removing
  one, delete the old folder under `~/.agents/skills/` by hand.
- Claude Code has a command of its own named `/recap`. A skill with a built-in's name is
  still loaded when I ask for it, but pick another name for a new skill.

The skills:

- **`recap`** writes the notes for the branch's recap page with the `recap` CLI and opens it.
- **`barn`** is about my other computers and how to reach them with `barn`: turul for power (GPU,
  Docker), puli for random things, kakas only to wake the others. Facts about them are written in
  the skill, so update it when a computer changes.

`home/dot_config/barn/executable_turul-docker` starts Docker Desktop on turul and lives there as
`~/.local/bin/turul-docker`. turul is not managed by chezmoi, so copy it over with `scp` after a
change.

## `ji`, the Jira CLI

`ji` is the CLI of `jira-cli-bridge`, its own repository.
`home/.chezmoiscripts/run_onchange_after_10-tools.sh.tmpl` installs it from its checkout with
`uv tool install --editable`, so `ji` follows the checkout; the folder is a private value. It
talks to Jira with my personal access token from the macOS Keychain (entry
`mcp-atlassian-jira`, stored with `ji token`). An agent never handles the token.

## Mail

`applemaild` is my read-only server for Apple Mail, its own repository in `~/code/applemaild`.
Its `./run` builds, signs and installs it. A LaunchAgent keeps it on `127.0.0.1:8025`, logs are
in `/tmp/applemaild.log`. Agents reach it over MCP as `applemaild` (`mail_search`, `mail_read`,
and so on); nothing in it can change mail.

- **Full Disk Access.** macOS has to allow it once: System Settings > Privacy & Security > Full
  Disk Access > `~/.local/bin/applemaild`. Without it the log says so and launchd tries again
  every 10 seconds. `./run` signs it with pick's certificate, so the permission survives a build.
- **The token.** Every request needs one. It is in `~/Library/Application Support/applemaild/token`
  and never in this repository. opencode reads that file (`{file:...}` in `opencode.json`), and
  Claude Code runs `applemaild token --header`.
- **Claude Code** gets it in the personal profile only, since the mailbox holds private mail.
  `run_onchange_after_51-mail.sh` adds it through `claude mcp add-json`, because Claude Code
  writes that file itself.
- **opencode** gets it from `opencode.json.tmpl`, only when the token file exists. On a new Mac,
  run `chezmoi apply` again after the server has started once.
- **New Gmail within seconds.** Gmail tells Mail late, so the server asks Google every 3 seconds
  whether there is new mail, and then has Mail check that account. Each account was allowed once
  with `applemaild google allow`, for headers only. What Google gave is kept beside the token and
  is not in this repository, so a new Mac needs it again: `docs/google.md` in applemaild.

## Not in this repository

These work on this Mac but a new one does not get them from here:

- **The `ccmux` hooks** in both profiles (`hooks/ccmux-*.sh` and the `hooks` of
  `settings.json`): `ccmux` installs them itself.
- **opencode's `plugins/atuin.ts`**: `atuin setup --only --agent-history` installs it.
- **Skills that other tools install** (`rex`, `ardia`, `cua-driver`) in
  `~/.config/opencode/skills/`, `~/.claude/skills/` and `~/.agents/skills/`. opencode reads
  all three. Claude Code under a profile reads none of them.
