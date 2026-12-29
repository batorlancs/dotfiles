---
name: commit
description: Create one commit in the repo's own message style, scoped to this session's work or to what you name, push it when it is the only commit to push and nothing has to be rebased, then report it. Use only when the user or the task brief asks for a commit
argument-hint: "[what to commit, or how]"
allowed-tools: Bash(git status:*), Bash(git log:*), Bash(git diff:*), Bash(head:*), Bash(git add:*), Bash(git commit:*), Bash(git push)
---

Create one git commit, push it when that is simple, and report it. Text the user gave with
the request says what to commit or how, and wins over the rules here.

## 1. Look

One Bash call:

```sh
git status --short --branch && git diff HEAD --stat && git log --oneline -15
```

If there is nothing to commit, say so in one line and stop.

That is usually all you need: you know what this session changed. Never run `git diff`
without a limit, a diff can be very large. For a file whose change you do not know, read only
its start, and no more than the message needs:

```sh
git diff HEAD -- <file> | head -n 40
```

## 2. Scope

- **No text**: what this session changed, plus changes that clearly belong to the same work.
  If this session changed nothing, everything.
- **Text that names a topic**: only the changes that belong to it, whoever made them.

A file that mixes in-scope and other changes goes in whole.

## 3. Message

Continue the pattern of the recent subjects, and never "upgrade" it to Conventional Commits:

- Area prefixes (`rex: ...`, `nvim: ...`): `area: summary`, with an area the log already has.
- Conventional Commits (`feat: ...`, `fix(api): ...`): the types and scopes already in use.
- No pattern yet: Conventional Commits.

Word the summary like the recent subjects (case, tense, length), with no period at the end.
Add a body only when the summary would not explain why. No `Co-Authored-By` trailer and no
other attribution.

## 4. Commit

One Bash call:

```sh
git add -- <new files> && git commit -m "<summary>" -- <paths> && git status --short --branch
```

`git add` takes only the untracked files in scope; leave it out when there are none.
`<paths>` is every file in scope, which keeps everything else out, staged or not. If the
commit fails (a hook, for example), show the error and stop. Never use `--no-verify`.

## 5. Push

Push only when the first line of that status is exactly
`## <branch>...<remote>/<branch> [ahead 1]`: the branch tracks a remote branch of the same
name and the new commit is the only one to push. Then run plain `git push`.

Anything else stays local: no upstream, more than one commit ahead, `behind` in the line, or
a rejected push. Never pull, rebase, merge, force or set an upstream.

## 6. Report

Only this:

1. The short hash and the summary on one bold line: **`a1b2c3d` rex: add x**
2. The committed files, one per line with the git status letter (`M`, `A`, `D`, `R`).
3. "Pushed to `origin/main`." or "Not pushed: <why>."
4. "Left uncommitted:" with the lines that status still shows, or "Nothing left uncommitted."
