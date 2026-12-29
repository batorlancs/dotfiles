---
name: recap
description: Build the recap page of the current branch - an interactive page that explains what the branch changed, in which order to read it, why each file changed, the decisions and what to check, with the diff. Use when the user asks for a recap, a walkthrough or an overview of a branch or of what an agent changed, or wants to review changes before a merge request
argument-hint: "[another base branch, what to focus on, a ticket or merge request link]"
allowed-tools: Bash(recap:*), Bash(git diff:*), Bash(git show:*), Bash(git log:*), Bash(git status:*)
---

Write the notes for this branch's recap page with the `recap` CLI, and open the page. Text
the user gave with the request can name another base, narrow the recap ("only the API
part"), say who it is for, or give a ticket or merge request link.

## First

Run these three, and follow what they print:

```sh
recap guide                     # how to write the notes: the format and the rules
recap facts | head -c 60000     # this branch: base, commits, changed files
recap project                   # what this project wants in a recap
```

If `recap` is not installed, say that `~/code/recap/run` installs it, and stop. If the user
named another base (a branch or a commit), pass it as `--base <ref>` to every `recap`
command.

## Then

1. Read the changes until you understand them: `git diff <baseSha>` for the whole branch,
   `git show <sha>` per commit, the untracked files the facts list, and the code around a
   change where the diff alone does not say why. Skip what you already know from this
   session.
2. Write the notes to a JSON file in a temp directory, never inside the repository.
3. Run `recap notes <file>`. When it lists problems, fix them and run it again until it
   prints the page's path.
4. Reply with the path of the page and at most three lines: what the branch does and what
   is most worth checking. The page says the rest.

## Rules

- If you wrote the code in this session, you know what you decided and what you did not
  verify: say so in the overview. If you did not, write only what the code,
  the commit messages and the user tell you.
- `ticket` and `mergeRequest` only when the user or this session gave them. Do not
  call Jira or GitLab to find them.
- Follow the project file as the guide says. When the branch shows that it is wrong or
  misses something, propose the lines in your reply. Do not edit it unless asked.
- When the user asks to write or update the project file (for example `project`): this is
  the one case where you change the repository. If `.recap/project.md` is missing, create
  it with `recap project --init`. Then read the repository (its layout, README, entry
  points, how its parts call each other) and fill in or correct each heading with what
  you can see in the code. Leave out what you cannot verify, delete template lines you did
  not fill, and reply with what you wrote. Do not write a recap in the same turn.
- A later message that asks to change the recap: edit the notes file and run
  `recap notes` again.
- Otherwise change nothing in the repository. Commit nothing.
