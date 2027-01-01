---
name: recap
description: Build the recap page of the current branch, which explains what it changed and why, with the diff. Use when the user asks for a recap, a walkthrough or an overview of a branch or of what an agent changed, or wants to review changes before a merge request
argument-hint: "[another base branch, what to focus on, a ticket or merge request link]"
allowed-tools: Bash(recap:*), Bash(git diff:*), Bash(git show:*), Bash(git log:*), Bash(git status:*)
---

Run `recap guide`, `recap facts` and `recap project`, and follow what they print. Pass
`--base <ref>` to every `recap` command when the user names another base.

- Say what you did not verify, and don't guess at reasons that the code, the commits or the
  user don't give.
- Keep the notes file outside the repository, and change nothing in the repository. Only when
  the user asks for the project file, write `.recap/project.md` (`recap project --init`).

Reply with the path of the page and at most three lines: what the branch does and what is most
worth checking.
