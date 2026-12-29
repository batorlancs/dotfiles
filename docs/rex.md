# Rex: terminal and multiplexer

**Rex is the terminal and the multiplexer.** When a request is about "the multiplexer", panes,
splits, sessions, tabs, terminal key bindings, pickers or popups, it means Rex
(`home/dot_config/rex/`). herdr, tmux and Ghostty are gone from this setup: don't add config
for them. Rex is its own macOS app (Rex.app, with a `rex` CLI and a server that keeps sessions
alive). Its `rex skill show` is the guide to the CLI.

- **Config**: `home/dot_config/rex/init.lua` (key bindings in Lua; `rex config reload` after a
  change, Rex does not watch it). ctrl+h/j/k/l and alt+cmd+arrows move between panes and nvim's splits: a pane running nvim, vim or fzf gets the key (alt+cmd+arrows go to nvim alone, as `<M-D-Left>` and so on), and nvim asks
  Rex (`rex focus <direction>`) at a split edge (`nvim/lua/config/nav.lua`, which knows Rex
  by `REX_BLOCK`). Those bindings are in `rex/nav.lua`, which `init.lua` requires.
- **Sessions on turul**: the config is read by the Rex *server*, and a session on turul runs on
  turul's own server, which reads only turul's `~/.config/rex/init.lua`. Without one there, no
  binding works in a turul session (alt+cmd+left reaches the shell and prints `1D`). That
  file is a copy of `nav.lua` alone, since turul has no nvim, lazygit or fd for the rest. turul is
  not managed by chezmoi: after changing `nav.lua`, `scp ~/.config/rex/nav.lua
  <turul>:.config/rex/init.lua` and run `rex config reload` there.
- **lazygit popup**: cmd+g (the `lazygit_popup` action in `init.lua`) shows lazygit in a Rex
  floating pane on the focused pane's repository. Each session keeps one running per repo,
  found by its label `lazygit <repo root>`: q, cmd+g or ctrl+q inside it hides it
  (`session.detach_block`, it keeps running) and cmd+g brings it back as it was, in any tab
  of the session. q is a lazygit custom command from `rex/lazygit.yml`, which the popup
  adds to the main config with `LG_CONFIG_FILE`; Q quits it. Hiding or quitting focuses the pane it was opened from, kept
  in `~/.cache/rex/lazygit/<block>` (Rex would pick another pane).
- **Projects, worktrees, other sessions**: three Rex palette pickers in `rex/sessions.lua.tmpl`
  (required from `init.lua`). A project is a git repo (every one under `~/code` and
  `~/dotfiles` four levels deep, plus any zoxide knows; one `sh` process with fd, zoxide and
  `git worktree list`, about 200 ms, done only by cmd+p's Open another project…), and each of its checkouts gets one session, named
  `<repo>` and `<repo>/<slug>` (`short_names` shortens the work repository, from `private.toml`) and placed
  after its repo's sessions.
  - cmd+p (`projects`): only the other projects that have a session (not the current
    one), latest first. Each row shows the branch of the worktree session you were last in there
    (where Enter goes), the project's other open worktrees, and that checkout's changes
    (`+staged ~changed ?untracked ↑ahead ↓behind`, or `clean`). Only this picker's last row,
    Open another project…, scans for repos without a session (or takes a typed `~/path`).
  - cmd+o (`worktrees`): the current project's other worktrees that have a session (not the
    current one), the main checkout first (star icon, `★ main checkout` and `main` on the
    row), then the latest gone to first, each with its changes. Open another worktree…
    lists the ones without a session. It only switches: worktrees are made and removed
    with `wt`. New worktrees live beside the main checkout in
    `<repo>.worktrees/<branch slug>`.
  - cmd+i (`others`): sessions that are not a project's, latest first; typed text starts a
    new one with that name in `~`, or `~/dir` one in that directory; New session… and
    Close session… rows.
  A new session has one unlabelled tab with a shell, in the checkout or in cmd+i's directory, and
  the tab shows its program's or agent's title: the tabs and splits are made by hand each time,
  so don't add a layout back. No `.env` copying: `wt sync
  env` is run by hand. `~/.local/state/rex/sessions.json` keeps which session is which
  checkout's (so an agent may rename a session; a session from before is found once by its
  label), the directory of cmd+i's sessions, and the order sessions were last gone to, which
  only the pickers see (each stamps the session it is opened from and the one it goes to).
  Calls on a session other than the action's own (focus, move, destroy) go through `rex api
  call -s`, because the config's Lua can't attach to another session. `worktree_open` and
  `worktree_close` are the `rex do` actions `wt` uses. Two more are for pick's Rex lists:
  `session_tree` returns every project with its checkouts, their sessions, branches and
  changes, and the sessions that are no project's, and writes nothing; `session_stamp`
  records that pick went to a session, so the pickers' order counts it.
- **`wt`** (`home/private_dot_local/bin/executable_wt`) is where worktrees are made and removed,
  from a shell; Rex only goes between them. Don't add creating or removing back to the
  pickers. A command with its name left out asks in fzf, with the name it runs straight
  through (what scripts and agents use; without a terminal a missing name is an error).
  - `wt new [<branch>] [--base <ref>] [--env]`: an existing branch (local or on origin) is
    checked out, another name is a new branch from origin's default branch or `--base`.
    Without a branch: one fzf list of the branches that have no worktree, where typed text
    that matches nothing (or ctrl-n) is a new branch, then a second list for its base
    (origin's default first, then the branch you are on). `--env` then runs `wt sync env`:
    its picker at a terminal, `--yes` elsewhere.
  - `wt rm [<branch|path>] [--force] [--delete-branch]`: `.` is the worktree you are in.
    Without a target: an fzf list (tab marks several) with each one's changes, unpushed
    commits and whether it is merged; one with uncommitted changes asks y/N first. The
    branch is kept, unless `--delete-branch` (ctrl-d in the list), which deletes it only
    when it is an ancestor of origin's default branch (so not after a squash merge).
  - `wt open [<branch|path>]`: only the Rex part of `wt new`, for a worktree that exists:
    goes to its session (`rex do worktree_open`, opened if needed) and prints the path.
    Without a target, an fzf list of the other worktrees, the main checkout included.
    Outside Rex it only prints the path.
  - `wt ls`, `wt sync env`.
  - In a Rex pane (`REX_BLOCK`) `wt new` goes to the worktree's session (`rex do
    worktree_open`) and `wt rm` closes it (`rex do worktree_close`); `--no-session` does
    the git part only, for an agent that must not move the screen.
- **Appearance**: settings live in user defaults, written by
  `home/.chezmoiscripts/run_onchange_after_40-rex-defaults.sh` (an opaque window: transparency 0, no pane glass;
  and the terminal font, OpenMono Nerd Condensed 13). OpenMono Nerd's terminal cut only ships
  at Normal width (600), so OpenMono Nerd Condensed is a copy of the official OpenMono Nerd
  1.002 fonts scaled horizontally to 525/600 (OpenMono's Condensed width, close to Iosevka's
  500) and renamed to its own family; both families are in `~/Library/Fonts`. The notes below
  on transparency apply only when it is turned up again.
  The theme is `rex/themes/Kanagawa Dragon` (see [theme.md](theme.md)). Its `background` is the pane colour
  (`bg_term`, a step below `bg_popup`: Neovim is transparent, so its floats in `bg_popup` need a
  darker pane behind them to stand out). What we learned tuning it (measured from screenshots, `screencapture`):
  - The theme loads live only through `rex do client.theme.import` (Remote Control on); Rex
    keeps its own copy in the `Workspace.customThemes` default, so check that, not the file.
    The window settings in defaults are read only when Rex starts: quit and reopen it.
  - Window and panes are both translucent and tinted with the theme colour, so both are
    "theme colour over the darkened desktop". `windowBrightnessPercent` darkens the desktop
    behind both; past about -55 the desktop is near black and lower values change nothing
    (the window stays about #171717 to #191919).
  - So the contrast between panes and window comes from the pane colour, not the brightness:
    with `bg_term` (#1c1c1c) panes show as about #191919, the same as the window; with
    `bg_popup` (#242424) about #1d1d1d. A lighter pane colour is the lever for more contrast.
    Turning off "Tint with Theme" (`client.setting.interface.appearance.tint`) changed nothing.
- **Menu bar**: macbar's agent widget reads Rex (see [macbar.md](macbar.md)).

Actions that drive the app (theme import) need Remote
Control on in Rex (Settings > General).
