---
name: rmslop
description: Remove AI code slop from the current branch - needless comments, abnormal defensive checks and try/catch, casts to any, style that does not match the file, emoji. Edits the code. Use only when the user or the task brief asks for it
argument-hint: "[base branch]"
---

Check this branch's changes against its base, and remove all AI generated slop introduced in
them.

The base is the branch the user named with the request, otherwise `origin/main`. Look at
`git diff $(git merge-base <base> HEAD)`, which covers the commits on the branch and the
uncommitted changes, and at untracked files from `git status --short`. Only touch lines this
branch added or changed.

This includes:

- Extra comments that a human wouldn't add or is inconsistent with the rest of the file
- Extra defensive checks or try/catch blocks that are abnormal for that area of the codebase
  (especially if called by trusted / validated codepaths)
- Casts to any to get around type issues
- Any other style that is inconsistent with the file
- Unnecessary emoji usage

Do not change behaviour beyond that and do not commit.

Report at the end with only a 1-3 sentence summary of what you changed
