# Keeping private things out

This repository is public. `.githooks/leak-check` looks for private things, and git runs it:

- **On commit** (`pre-commit`, `commit-msg`): the lines and file names being added, the message,
  and the commit email, which has to be GitHub's noreply one.
- **On push** (`pre-push`): every outgoing commit, so a value that a later commit removed is found
  too. Also the names of branches and tags.
- **In `just check`**: every file that git does not ignore, and that the hooks are on.
- **On GitHub**: the same `just check`, without `private.toml`. It runs after the push, so it is an
  alarm and not a lock. GitHub's own push protection refuses tokens it knows.

## What it finds

- Every value in `private.toml` of three characters or more, in any case, and the host in
  `user@host`.
- Email, IP and MAC addresses and Tailscale names that are not placeholders.
- Files that hold secrets by their name: `.env`, `*.pem`, `service.json`, a copy of `private.toml`.
- Tokens, passwords and keys that [gitleaks](https://gitleaks.io) knows.

It prints where the leak is and what kind, never the value. A hook refuses when it cannot check,
for example without `gitleaks` or `private.toml`. A worktree uses the main checkout's
`private.toml`.

## What it cannot find

Something private that is not in `private.toml` and looks like ordinary text, such as a new
client's name. Add such a word to `private.toml` under any key and it is refused from then on. It
does not look inside pictures, and `--no-verify` skips it.

## When it refuses

Move the value to `private.toml` and use it in a template. For a false alarm, add what was printed
and the path to `private.toml`:

```toml
[private.leaks]
allow = ["IP address docs/some-note.md"]
```

The exception covers that kind of finding in that whole file.

If something was already pushed, change the password or token first. Rewriting history does not
take back what was copied or cached.

## Turning it on

`./install` does it, and `just hooks` does it in a checkout that is already there.
`just check-history` looks through every commit, which is worth doing after adding a value to
`private.toml`.
