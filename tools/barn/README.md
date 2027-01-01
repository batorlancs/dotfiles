# barn: my computers

Written in Blood, a language in pre-alpha, so stay on the version in `package.blood`.
`./run` builds it and installs `~/.local/bin/barn`; `chezmoi apply` does the same after a
change to the source (`home/.chezmoiscripts/run_onchange_after_11-barn.sh.tmpl`). It was a Python script
before, and called fleet. The Python one is in the history of the old repository,
`dotfiles-old` (`git log -- home/private_dot_local/bin/executable_barn`).

It shows which of my computers are on and works on one of them: `barn` or `barn status` lists all, `barn turul` connects,
and `barn turul <action>` is `status`, `wake`, `sleep` (`--when-done`, `--cancel`, `--force`),
`off`, `restart`, `run`, `forward`, `screen`, `doctor` or `windows`; `barn --help` describes them.

`barn all <action>` does one action on every computer, one after the other, and only for
the ones in `EVERY` in `src/hosts.blood`: `status`, `wake`, `sleep` (with its options) and `doctor`.
One computer that fails does not stop the rest (the exit status is 1 then), and
`barn all sleep` passes over one that is already asleep or off. The other actions need one
computer, on purpose: `off` and `restart` are asked about one at a time. An action with no
computer (`barn sleep`) changes nothing and prints the commands it could have been. So
`all`, `help` and the action names cannot be a computer's name in `hosts.toml`.

The help (`barn --help`, also after a computer or an action) is a Markdown document, in
`src/help.blood`: a usage code block, the table of actions (`ACTION_HELP`, with a ✓ for the
ones `all` takes, from `EVERY`), a list of the options, a quoted note on `off` and
`restart`, the computers with their `about` from `hosts.toml`, and examples. In a terminal
`glow` draws it (Charm's Markdown renderer, from Homebrew), in the colours of
`home/dot_config/barn/help-style.json.tmpl`, a glamour style from the palette (the code
blocks come out in the nearest of the 256 colours, which is glamour's doing). `barn`
prints glow's output itself: drawing to the terminal directly, glow first asks it for its
colours and waits (10 seconds where nothing answers). Piped, or without glow, the Markdown
is printed as it is, which is what agents read. glow does not wrap a code block, puts a
list item's second line under the bullet and wraps long table rows, so the text is written
to fit 80 columns: a code line under 72 characters, a list item under 76, an action's
description under 46.

- **Computers** are in `home/dot_config/barn/hosts.toml.tmpl`; adding one is adding a table there.
  Addresses come from `home/.chezmoidata/private.toml`, which is not in git.
  One without `ssh` only shows as online or offline. Names are Hungarian, and
  only `barn` uses them: Windows and Tailscale keep their own.
- **Pictures**: each computer has two small pixel pictures, `[<name>.art]` in `hosts.toml`:
  `pixels`, the computer when it is on (turul is the falcon with its wings spread, puli the
  dog from the front), and `asleep`, when it is not (the falcon perched with its eye
  closed, the dog lying down). One without art gets a monitor, its screen off when asleep
  (`src/monitor.blood`); art without `asleep` uses `pixels` for both. `colors` gives each
  colour a letter and the two grids are made of those letters, up to 24 rows high (`TALL`).
  `barn` draws them as real images with the Kitty graphics protocol, which Rex understands:
  `ROWS` (3) lines of text high, each pixel a whole number of screen pixels (4 on the Mac's
  own screen), so it is sharp. Nothing is dimmed: a computer that does not answer is its
  sleeping picture with two `z`s rising beside it, one that was turned off from here the
  sleeping picture alone, and a yellow `!` beside the awake one is trouble (no ssh, no
  WSL). `look()` decides, the same in the barn and in
  `card()`, which puts the picture beside what `barn` says about one computer (`barn <name>
  status` and the results of `wake`, `sleep`, `off` and `restart`). The help starts with
  all of them awake, side by side.
- **The barn**: `barn` alone (and `barn status`, `barn all status`) draws one image, the
  barn with its gable end open and a stall for each computer, its name on a board over the
  stall (`scene()` builds it from pixels in `src/scene.blood`: `STALL`, `HIGH`, `POST`, `GABLE`
  and `EAVE` are its sizes, `letters` in `src/art.blood` those of the boards). A computer that is on stands
  in a lit stall under a burning lantern; one that is not sleeps in the straw of a stall
  whose lantern is out. Above the roof is the sun from 7 to 19 by this Mac's clock, else
  the moon and stars. Under each stall, in its middle, are the state and what the list
  said after it, wrapped to the stall's width. As many stalls as fit the terminal's width
  are one barn, the rest go into another one below. Each stall is
  filled in as its computer answers, about 3 seconds when one is asleep.
- **Loading**: `src/loader.blood` is the one place for what is shown during a wait, from the first
  question to the result (`step()`, then `done()`), so nothing jumps or is printed twice. It
  appears after 0.2 s; with pictures it is the computer's card or the barn, elsewhere one
  spinner line, and nothing at all when stdout is not a terminal. The picture is the
  computer's **pose**, what is known of it (`Pose` in `src/art.blood`): a grey
  shape while it is checked, asleep and breathing with `z`s while the wake packets go out,
  its eyes open once it answers (`stirring`), then it gets up; `sleep` plays that backwards,
  and an awake one only blinks or moves a little now and then. Keep it that quiet: only the
  animals move, not the barn, the lanterns or the sky.
- **What moves** is in `[<name>.art]` too: `idle`, `waking` and `breath`, described at the top
  of `hosts.toml`. A small change is a list of `"column row letters"` over the picture, a big
  one a grid of its own. `look()` picks the picture for a pose and a tick.
- **Where pictures are drawn**: only where `Ctx.cell` in `src/term.blood` is set: at a terminal
  whose `TERM_PROGRAM` is rex or ghostty (or kitty), not inside Neovim's terminal. Anywhere
  else, piped output included, there are no pictures and the output is what it was before
  them, which is what agents and scripts read. The text is printed first and the picture
  put beside it afterwards, so a card at the bottom of the screen has scrolled before the
  picture is placed. To see a change, run `barn` in a Rex pane that is on screen: `rex
  capture` shows only the text, and a pane on a tab that was never shown says its
  characters are 8 by 16 pixels, so pictures drawn there are the wrong size.
- **Names from when it was fleet**: the setup scripts (`linux-setup.sh`,
  `linux-tpm-unlock.sh`, `windows-ssh.ps1`) name what they install on the other computer
  after barn, and remove the same thing under its fleet name. A computer set up before the
  rename keeps the fleet names (they work the same) until its script is run there again.
  Those `rm` lines and the one firewall line are the only places that still say fleet.
- **Nothing is installed on the other side** (but kakas' health log): the script sends its `AGENT` part over ssh each
  time. `sleep --when-done` leaves a copy in `~/.cache/barn` there and runs it as the user
  service `barn-sleep`, so the Mac can be closed.
- **puli** (called think before) is a ThinkPad X270 with Omarchy (Arch), `os = "linux"`. A Linux computer needs
  `home/dot_config/barn/linux-setup.sh` run on it once with sudo (its first lines say how): a
  polkit rule that lets the user suspend, turn off and restart over ssh, NetworkManager's `wake-on-wlan` set to
  magic packet (`barn puli doctor` checks both), and a closed lid that does not suspend
  while plugged in. It never locks by itself, by my choice, set on puli in its own config:
  `idle.lock` in `~/.config/omarchy/shell.json`, the lid binding in `~/.config/hypr/bindings.lua`
  and `omarchy-sleep-lock.service` disabled (`.before-nolock` files beside the first two are
  the originals). Its disk is encrypted: after a restart it waits for
  the disk password at its keyboard, then logs in by itself and starts Sunshine.
  `home/dot_config/barn/linux-tpm-unlock.sh`, run there once with sudo, lets its security chip
  unlock the disk instead (`--undo` takes it back; the password stays the fallback).
- **kakas** is a Raspberry Pi 5 (Raspberry Pi OS Lite, on Wi-Fi) and the **guard**, `guard = true`
  in `hosts.toml`: always on, at home, on the tailnet, so the others can be woken from
  anywhere. `barn kakas sleep` refuses, `barn all sleep` passes over it, `off` asks for a y
  and then for its name. It is drawn on a fence beside the barn, calling to it
  (`yard()` in `src/scene.blood`), after the others whatever its place in `hosts.toml`.
  `home/dot_config/barn/guard-setup.sh`, run there once with sudo, masks suspend, makes a
  touch of its power button do nothing, allows `off` and `restart` over ssh, turns off
  Wi-Fi power saving, and starts `barn-health.timer`. Its sudo password is in this Mac's Keychain
  (`security find-generic-password -s raspberrypi`).
- **Health**: `status` has the processor's use and its temperature (not under WSL), and
  `warnings()` in AGENT is the one place that decides what is wrong: heat (75 °C on a
  Pi, 90 elsewhere), too little power or slowed down by heat (a Pi's firmware says so), memory or
  disk over 90% full, a health log that stopped. They are in `barn <name> status`; for the guard
  also in the barn, as `warning` and the `!`. `barn-health.timer` writes a line every 5 minutes to
  `/var/lib/barn-health/log` on kakas, 7 days of them; `status` shows the last day, one bar
  for each hour's highest. Nothing tells me of a warning by itself: it shows when `barn` runs.
- **Screens** all go one way: Sunshine on the computer that is shown, Moonlight on the one
  that looks (`brew install --cask moonlight` here), and `barn <name> screen` opens it, over
  the home network when both are on it, else over Tailscale. Each pair of computers is paired
  once with `--pair`. It needs no `ssh` in `hosts.toml`, only an address. Not RustDesk: it
  cannot control a Hyprland desktop. Not Parsec: it cannot show a Linux one. Omarchy's own
  `omarchy-install-service-sunshine` (4.0.1) enables a service name the package no longer
  has; the name is `app-dev.lizardbyte.app.Sunshine.service`.
  On Hyprland `~/.config/sunshine/sunshine.conf` needs `capture = wlr`: without it Sunshine
  (since 2026.914) waits at every start for someone to answer the share dialog on that screen.
  puli's also has `hevc_mode = 1` (only H.264): its Intel driver (26.3.5) fails on Sunshine's
  HEVC, which crashes Sunshine as soon as a stream starts.
- **Waking** is a magic packet over Wi-Fi: only from the home network, and only from sleep,
  not shutdown. kakas sends it (AGENT's `send`), so this Mac can be anywhere; at home the Mac
  sends it too, which still works when kakas is off. On turul it needs "Resume By PCI-E Device" enabled in the BIOS and
  `powercfg /deviceenablewake` for the Wi-Fi card. Windows logs such a wake as "Power Button".
  turul's own power button is set to sleep, not shut down, in every power plan
  (`powercfg /setacvalueindex <plan> SUB_BUTTONS PBUTTONACTION 1`), so a press keeps it
  wakeable.
- **Tailscale key expiry is off** for turul, puli and kakas (admin console, the machine's menu,
  "Disable key expiry"): an expired key drops a computer off the tailnet until someone signs
  in again at it. A computer added later needs the same.
- **turul's WSL** starts at the Windows login through the scheduled task "WSL SSH Proxy"
  (`C:\Users\NZXT\update-wsl-proxy.ps1`, not tracked here), which forwards port 22 to WSL's
  address and leaves a hidden `sleep infinity`; without it Windows stops WSL after a minute.
  Windows signs in by itself after a start, so WSL is
  back about 100 seconds after a restart with nobody at the PC.
- **turul's backup way in** is Windows' own ssh server (`windows = "nzxt@...:2222"` in
  `hosts.toml`): port 2222, open only to Tailscale addresses, key only, a PowerShell with
  administrator rights. It is a service that starts with Windows, so it answers when WSL
  does not. It is only a backup: `barn turul windows [<command>]` is the one thing that
  goes through it, and everything else stays on WSL. `barn` says "no WSL" when only it
  answers, and `doctor` checks it and prints the command that starts WSL again
  (`barn turul windows 'schtasks /run /tn "WSL SSH Proxy"'`, which needs Windows signed
  in). `home/dot_config/barn/windows-ssh.ps1`, run once on turul (its first lines say
  how), set it up: `sshd_config` and `administrators_authorized_keys` in
  `C:\ProgramData\ssh`, the firewall rule `barn-windows-ssh`, and the `sshd` service.
  After changing the script, run it there again.
- **Off and restart are mine, never an agent's.** `barn <name> off` and `barn <name>
  restart` ask "[y/N]" and go on only for a typed y. Without a terminal they refuse, and
  on purpose there is no option that answers for me: off is the one state wake cannot
  undo (only the power button turns the computer on again), so an agent that wants a
  computer out of the way uses `sleep`. Don't add a `--force` or `--yes` to them, and
  don't go around them (`shutdown`, `systemctl poweroff`, the Windows way in). Neither is
  forced: a program with unsaved work holds Windows up and it stays on. `restart` waits
  until ssh answers again; on turul both go through Windows' own ssh when WSL does not
  answer. On Linux they need `linux-setup.sh` (its polkit rule allows suspend, power-off
  and reboot over ssh; `doctor` checks it). puli may wait for its disk password after a
  restart unless `linux-tpm-unlock.sh` was run on it.
- An unreachable computer is "offline", because sleep and shutdown look the same from
  here; "asleep since" and "off since" are only what `barn` itself did
  (`~/.local/state/barn/state.json`).
