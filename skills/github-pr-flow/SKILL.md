---
name: github-pr-flow
description: Drive one open GitHub pull request to merge-ready and merge it - preflight the host and gh login, fix CI, handle review threads in rounds (High-severity findings are never parked), merge after two clean polls, then sync the working branch after a squash merge. Holds the PR scripts (pr-watch, pr-threads, pr-reply, pr-resolve, pr-merge, pr-cleanup, pr-sync-branch). Use for "make this PR ready", "fix the review comments", "is PR 123 ready to merge", "merge it". Not for splitting a large branch (use pr-split), writing the PR description (use pr-describe), or shipping pending work end to end (use pr-to-main).
compatibility: Requires git and GitHub (gh CLI); Bash (Git Bash on Windows) and Python 3 for the scripts.
metadata:
  suite: ai-sdlc
  sdlc-stage: ship
---

# GitHub Pull Request Flow

One PR already exists: follow [Merge readiness](references/MERGE-READINESS.md). Before the first push or PR write, run `pr-preflight.sh`: exit 30 (another host) or 31 (gh not signed in) stops the work before anything is written.

Read the repo's `AGENTS.md`, contribution guide, CI workflow and any PR playbook first (the playbook path is the `mergePlaybook` key of `.ai-sdlc.json` when the repo has one). Its test commands, protected files, required reviewers and merge rules win over this skill.

## Rules

- Never switch branches, force-push or discard changes in the user's current worktree while a PR is in flight. Work in a separate worktree (see the `pr-to-main` skill, or the snapshot steps in the [pr-split](../pr-split/SKILL.md) guide). Do not use `git stash push` to move the user's changes.
- Never approve your own PR (GitHub blocks it). Never merge without the CI-green and zero-open-threads bar; `--admin` skips an approval gate only where the user authorized it.
- Use the scripts, not hand-written `gh`/GraphQL: they paginate, print both id spaces, and encode the polling rules.

## Scripts

Run from inside the repo: `bash "<skill-folder>/scripts/<name>"`. On Windows use Git Bash (not WSL). Need `gh` and Python 3 (`pr-watch.sh`, `pr-update-branch.sh` need only `gh`).

| Script | Use |
|---|---|
| `pr-preflight.sh` | Before the first push or PR write: the remote is on GitHub (`$GH_HOST` or github.com; `.ai-sdlc.json` `vcsHost`, default `github`) and `gh` is signed in there. Exit 30 host, 31 auth. `test-pr-preflight.sh` is its self-test. |
| `pr-watch.sh --loop <n>` | The only wait loop. Threads first, then branch state, then CI; quiet until something needs action; exit 10 = threads open, 16 = round limit (fix the High threads, park the rest), 17 = call again. |
| `pr-threads.sh <n> --text` | Open threads with ids and full text, one call. |
| `pr-reply.sh`, `pr-resolve.sh` | Reply (REST comment id) then resolve (GraphQL thread id). |
| `pr-merge.sh <n> [--admin]` | Two clean polls, merge, verify MERGED. |
| `pr-update-branch.sh <n>` or `--all` | Bring a BEHIND branch up to date (API, no checkout). |
| `pr-cleanup.sh <worktree> <branch> [--fold]` | After merge: remove the worktree, delete the branch, prove the parent tree's dirty files are already on the default branch. Does NOT merge the default branch into the parent's branch unless `--fold` (squash-only repos must use `pr-sync-branch.sh`). Never discards a file it cannot prove is already merged. |
| `pr-sync-branch.sh <pr-number \| commit> [--branch B] [--dry-run] [--push]` | After a squash-merge: move the working branch (reset, or `rebase --onto` past the shipped commits) so it matches the default branch with no merge commit. `--push` = `--force-with-lease` pinned to the remote tip, only with the owner's OK. `test-pr-sync-branch.sh` is its self-test (39 checks). |
| `pr-ready.sh <n>` | One-shot readiness check (not part of the normal flow). |

Each script's header comment is its usage doc.

## Efficiency rules (each saves a CI cycle or many tokens)

1. Request the review bot the moment the PR opens; self-review the diff before the first push (the [pre-push](../pre-push/SKILL.md) skill does this and runs the checks).
2. Do not wait for CI: findings land mid-run. `pr-watch.sh --loop` handles it.
3. Fix every open thread, then push once per round. Cancel superseded CI first; CI restarts by itself.
4. From the 4th bot review (`PR_ROUND_LIMIT`, default 4) lower-severity findings are parked, not fixed; High-severity findings ([definition](references/MERGE-READINESS.md#high-severity)) are never parked: keep fixing them until none is unresolved.
5. A review bot can be invisible in `reviewRequests`; check `gh api repos/<owner>/<repo>/pulls/<n>/reviews`.
6. Keep logs and large outputs out of the conversation: read only the failing step.
