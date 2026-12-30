# dotfiles

My macOS setup: a tiling desktop, a terminal that is also the multiplexer, and one colour
palette (Kanagawa Dragon) for all of it. Managed with [chezmoi](https://chezmoi.io).

## What is in it

| | |
| --- | --- |
| Terminal and multiplexer | Rex, with Lua key bindings and project pickers ([notes](docs/rex.md)) |
| Editor | [Neovim](home/dot_config/nvim) |
| Shell | zsh with Powerlevel10k, in [`home/dot_config/zsh`](home/dot_config/zsh) |
| Windows | Spaceman, one app per workspace ([notes](docs/spaceman.md)), and borders |
| Browser | Ardia ([notes](docs/browser.md)) |
| Files and git | yazi, lazygit, delta |
| Coding agents | Claude Code, opencode and pi ([notes](docs/agents.md)) |
| Colours | one file, [`colors.toml`](home/.chezmoidata/colors.toml) ([notes](docs/theme.md)) |

## How it is laid out

| | |
| --- | --- |
| [`home/`](home) | mirrors `$HOME`: the only folder chezmoi deploys |
| [`home/.chezmoiscripts/`](home/.chezmoiscripts) | what runs on `chezmoi apply`, numbered in order |
| [`tools/`](tools) | commands that are built, each with a `./run` |
| [`docs/`](docs) | how each part works |
| [`Brewfile`](Brewfile) | what the setup needs from Homebrew |
| [`AGENTS.md`](AGENTS.md) | the rules, and where a new thing goes |

## My own tools

Programs with their own repository. `chezmoi apply` installs the ones that are missing, from
the list in [`tools.toml`](home/.chezmoidata/tools.toml).

| | |
| --- | --- |
| [macbar](https://github.com/batorlancs/macbar) | the menu bar, in SwiftUI ([how it is set up here](docs/macbar.md)) |
| [pick](https://github.com/batorlancs/pick) | the launcher, in SwiftUI ([how it is set up here](docs/pick.md)) |
| [recap](https://github.com/batorlancs/recap) | a page that explains what a git branch changed |
| applemaild (no remote yet) | a read-only server for Apple Mail, for agents and my own client ([how it is set up here](docs/agents.md#mail)) |

Commands that live here:

| | |
| --- | --- |
| [`barn`](tools/barn) | which of my computers are on; connect to one, wake it, put it to sleep |
| [`wt`](docs/wt.md) | makes and removes git worktrees |
| `ct` | forwards the ports of my work project from the desktop PC |
| `cs` | syncs my work project to the desktop PC |
| `spaceman-fullscreen` | keeps chosen workspaces in Spaceman's Fullscreen Layout |

## New machine

```sh
git clone https://github.com/batorlancs/dotfiles.git ~/dotfiles
~/dotfiles/install
```

`install` sets up Homebrew and what the [`Brewfile`](Brewfile) lists, Oh My Zsh with
Powerlevel10k, uv and Bun. The first run stops after it has made
`home/.chezmoidata/private.toml` from the example: fill in the real values and run it again,
and it applies everything. `barn` is written in Blood, which has to be installed by hand
([notes](tools/barn/README.md)).

These are my own settings, with my name and paths in some of them. Take the parts you like
rather than applying all of it.

## Every day

Files under `home/` are the source, and the ones in `$HOME` are copies.

| | |
| --- | --- |
| See what would change | `chezmoi diff` |
| Write the changes to `$HOME` | `chezmoi apply` |
| Take back an edit made in `$HOME` | `chezmoi re-add <path>` |
| Track a new file | `chezmoi add <path>` |
| Check the repository before a commit | `just check` |
