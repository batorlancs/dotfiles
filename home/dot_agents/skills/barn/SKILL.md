---
name: barn
description: Use the user's other computers through the barn CLI - turul (desktop with an RTX 4080 SUPER, CUDA, 32 threads, Docker), puli (a spare Linux laptop) and kakas (the Raspberry Pi that wakes the others). Use when the user mentions one of them, the desktop, the remote machine or the GPU, or when a task needs a GPU, CUDA, a heavy Docker build or a long training or benchmark run that should not run on the Mac.
---

- **turul** is for power: a GPU with 16 GB, 32 threads, 30 GB RAM, Docker. Ubuntu in WSL2.
- **puli** is for random things and experiments: a small Arch laptop (Omarchy, 4 threads), not
  set up much yet, so check that a tool is there.
- **kakas** is always on and wakes the others. Look, but run no work there.

```sh
barn                                  # which are on
barn <name> run 'cd <dir> && <cmd>'   # wakes it if needed, returns the exit code
barn <name> status                    # load and what runs: look before heavy work
barn <name> doctor                    # when it does not answer
```

`barn --help` has the rest. The addresses for `rsync` and `scp` are in
`~/.config/barn/hosts.toml` (`ssh`).

- Never turn one off or restart it, in any way. Put one to sleep only when I ask, and use
  `--force` only when I say so.
- Edit code on the Mac and `rsync` it to a directory of its own, without `.git`, `.venv` and
  `node_modules`. Change nothing outside that directory. A repository with its own way of
  syncing says so in its own skills.
- Touch no container or volume you did not start, and never prune.
- A command dies with its connection: run long jobs detached (`tmux` on turul) with a log, and
  clean up after.
- There is no passwordless `sudo`: give me the command instead.
- On turul, `docker: command not found` means that Docker Desktop is stopped: run
  `~/.local/bin/turul-docker` there (source: `~/.config/barn/turul-docker`). Never stop or
  restart Docker Desktop.
- `barn turul windows '<PowerShell>'` is the backup way in, only for when WSL does not answer.

Reply with what ran where and what is still running.
