# wt: git worktrees

`wt` creates and removes git worktrees from the shell. Rex only switches between
them (cmd+o). The script is `home/private_dot_local/bin/executable_wt`, deployed
to `~/.local/bin/wt`.

Run it anywhere inside a repository (the main checkout or any worktree), or
point it at one with `wt -C <dir> ...`.

## At a glance

| Command                | What it does                                                     |
| ---------------------- | ---------------------------------------------------------------- |
| `wt new`               | Pick or type a branch in fzf, pick its base, create the worktree |
| `wt new <branch>`      | Create the worktree straight away                                |
| `wt rm`                | Mark worktrees in fzf and remove them                            |
| `wt rm <branch\|path>` | Remove that one (`wt rm .` is the one you are in)                |
| `wt ls`                | List the worktrees                                               |
| `wt sync env`          | Copy the main checkout's `.env` files into this worktree         |

The rule: **leave the name out and `wt` asks in fzf; give the name and it runs
straight through.** Without a terminal (scripts, agents) a missing name is an
error, never a prompt.

## Where worktrees live

Beside the main checkout, in `<repo>.worktrees/<branch slug>`. The slug is the
branch name with everything but letters, digits, `.`, `_` and `-` turned into `-`:

```
~/code/acme/acme-frontend                              main checkout
~/code/acme/acme-frontend.worktrees/feat-123-login     branch feat/123-login
```

## wt new

```
wt new [<branch>] [--base <ref>] [--env] [--no-session]
```

What happens to the branch name:

- **It already has a worktree:** nothing is created, you get that worktree.
- **It exists, locally or on origin:** it is checked out in a new worktree.
- **Anything else:** it becomes a new branch, started from origin's default
  branch (`origin/main`), or from `--base <ref>`. The new branch does not track
  its base.

The path of the worktree is the only thing printed to stdout, so
`cd "$(wt new feat/1 --no-session)"` works. Everything else goes to stderr.

### Interactive: `wt new`

**1. The branch.** A list of the branches that have no worktree yet, local and
on origin, latest commit first, with a log preview.

| Key    | Result                                                                                         |
| ------ | ---------------------------------------------------------------------------------------------- |
| enter  | Check out the highlighted branch. If what you typed matches nothing, create it as a new branch |
| ctrl-n | Create what you typed as a new branch, even when it matches a row                              |
| esc    | Cancel                                                                                         |

**2. The base.** Only for a new branch. origin's default branch is first, the
branch you are on is second (for stacking work on it), then the rest, latest
first. Enter picks, esc cancels.

So typing a name and pressing enter twice gives the same as `wt new <name>`.

**3.** It prints one line, for example
`feat/123-login from origin/main → ~/code/acme/acme-frontend.worktrees/feat-123-login`,
creates the worktree and goes to its Rex session.

### `--env`

Runs `wt sync env` in the new worktree. At a terminal you get its picker, and
cancelling it keeps the worktree. Without a terminal it copies every file
(`sync env --yes`).

## wt rm

```
wt rm [<branch|path>] [--force] [--delete-branch] [--no-session]
```

- The target is a branch name or a path. `.` is the worktree you are in.
- The main checkout is never removed.
- **The branch is kept**, unless you ask otherwise (below).
- A worktree with uncommitted changes is refused; `--force` removes it and
  loses them.

### Interactive: `wt rm`

A list of every worktree but the main checkout. Each row shows the branch and:

- `clean` or `N changed`: uncommitted files
- `N unpushed`: commits that are on no remote
- `merged into origin/main`: nothing on it that the default branch lacks

The preview shows `git status` and the last commits.

| Key    | Result                                                               |
| ------ | -------------------------------------------------------------------- |
| tab    | Mark several                                                         |
| enter  | Remove the marked ones (or the highlighted one), keep their branches |
| ctrl-d | Remove them and delete each branch that is merged                    |
| esc    | Cancel                                                               |

A worktree with uncommitted changes asks `Remove it? [y/N]` first. Answering no
keeps that one and carries on with the others.

### Deleting the branch

ctrl-d in the list, or `--delete-branch` with a name. The branch is deleted only
when it is an ancestor of origin's default branch. If not, the worktree is still
removed and `wt` says it kept the branch.

A branch that GitLab **squash-merged** is not an ancestor of the default branch,
so it is kept. Delete it by hand with `git branch -D <branch>`.

Unpushed commits do not need a confirmation: they stay on the branch, and the
branch stays unless it is merged.

## wt ls

```
feat/123-login  ~/code/acme/acme-frontend.worktrees/feat-123-login  3 changed
main            ~/code/acme/acme-frontend                           clean, main checkout
```

## wt sync env

```
wt sync env [--yes]
```

Run inside a worktree (not the main checkout). It lists the `.env*` files of the
main checkout that are missing or different in this worktree, then copies them.

- tab marks a file to **skip**, enter copies the rest, esc copies nothing.
- `changed` rows overwrite the worktree's copy.
- The preview shows the variable names, never the values.
- `*.example` files are never copied.
- Paths matching `.wtignore` in the main checkout's root are left out
  (gitignore syntax).
- `--yes` copies everything in the list without asking.

## Rex sessions

Each checkout has one Rex session. When `wt` runs in a Rex pane:

- `wt new` goes to the worktree's session, creating it if needed (three tabs:
  nvim; two shells; two shells).
- `wt rm` closes the session of each worktree it removed. If you removed the
  one you are in, that session closes last, and takes the shell with it.

`--no-session` on either does the git part only. Agents use it so they do not
move your screen. A worktree made that way has no session yet: cmd+o's
_Open another worktree…_ row opens it.

Outside Rex (plain ssh, another terminal) `wt` is git only.

Moving between worktrees is Rex's job:

| Key   | Picker                                                |
| ----- | ----------------------------------------------------- |
| cmd+o | This project's other worktrees                        |
| cmd+p | Other projects, back to the worktree you were last in |
| cmd+i | Sessions that are not a project's                     |

## For scripts and agents

```sh
path="$(wt -C ~/code/acme/acme-frontend new feat/123-login --no-session --env)"
wt -C "$path" rm . --no-session
```

Always name the branch or target, and pass `--no-session`.

## How it fits together

- `wt` owns everything about git: the worktree's path, how the branch is made,
  when a worktree may be removed.
- Rex (`home/dot_config/rex/sessions.lua`) owns the sessions. `wt` asks it
  through two actions: `rex do worktree_open path=<worktree>` and
  `rex do worktree_close path=<worktree>`.
- Rex's pickers never create or remove a worktree.

To add a command, write a `cmd_<name>` function in the script and add it to
`usage` and to the `case` at the bottom. After editing, run
`chezmoi apply ~/.local/bin/wt`.
