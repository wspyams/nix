---
name: git-delivery
description: Write commit messages, pull request and issue text and review replies that follow the repository's conventions, and clean up after a merge. Use when committing, opening or updating a PR or issue, answering a review, or finishing after a merge.
---

# Git delivery

Adapted from [ryan4yin/nix-config](https://github.com/ryan4yin/nix-config) (MIT, see `LICENSE`).

A diff that needs a long explanation should be fixed first: rename the thing, split the commit, or put the reason in a comment. The text carries only
what the diff cannot show. This skill authorizes nothing: the global rules decide whether to commit or push.

## Before writing

1. Read `git log --no-merges -n 20 -- <paths>`, the contributing guide and the PR template. The repository's conventions win over what follows.
2. Know what the change is compared with and where it goes. Report a wrong identity or account; do not edit the Git config.
3. Describe what is delivered: the staged diff for a commit, the whole diff against the base for a PR. Not the task, and not earlier attempts.
4. If you do not know the reason, ask. Do not invent one.

## Commit messages

- Subject: the repository's style, in the imperative. Aim at 50 characters, never above 72.
- Body: none if the subject and the diff say it all. Otherwise one to three sentences: why, and any effect the diff does not show, such as data
  deleted, a stored format that changes meaning, or a running system that is touched.
- Not in a body: lists of files, how the problem was found, options not taken.
- Trailers go last. If a hook rejects the commit, nothing was committed: fix the cause and commit again, without `--amend`.

## Pull requests

- Look for an open PR of the same branch first.
- Title: a commit subject for the whole change.
- Body: at most about 80 words, or 160 with migration or rollback steps or a risk to weigh. Start with the changed behaviour. Tick only boxes that are true.
- Say which checks ran and on which commit. A build does not show that it works at runtime, and a result from before the last change is out of date.
- `Fixes #123` only for an issue this change really solves.
- When later commits change the scope or the risk, rewrite the title and the body.
- Pass long text from a file (`gh pr create --body-file`). Read the exact text once more for private names, paths and addresses before it goes out.

## Review replies

- Check every comment against the code. Reviewers and bots can be wrong; ask if a comment is unclear.
- If the code was misread, make the code clearer first.
- Reply in the thread and name the commit. Short when you agree; the full reason when you do not.
- Never claim a fix or a check that did not happen.

## After a merge

Only for a PR you opened, and only once it is confirmed as merged. Remove the branches and worktrees that the task made, found from what you did and not
by a name pattern. Use `git branch -d`; if it refuses, report it. Fast-forward `main` only in a clean checkout. Deleting a remote branch needs its own yes.
