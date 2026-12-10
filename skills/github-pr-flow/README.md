# GitHub PR Flow Skill

Tool-neutral skill and helper scripts for GitHub pull requests. **This folder is the canonical source** of the PR scripts: copies in other repos and in personal skill folders are generated from it with `sync.sh`.

## Requirements

Git, `gh` (signed in), Bash and Python 3 (Git Bash or WSL on Windows). Scripts find the repo from the current directory; nothing is hardcoded.

## Files

- [SKILL.md](./SKILL.md): rules and script table
- [Merge readiness](./references/MERGE-READINESS.md): the loop, thread handling, round limit, High severity, merge, branch sync
- `scripts/`: `pr-preflight.sh` (host and login check), `pr-watch.sh` (poll loop), `pr-threads.sh`, `pr-reply.sh`, `pr-resolve.sh`, `pr-merge.sh`, `pr-update-branch.sh`, `pr-cleanup.sh`, `pr-sync-branch.sh`, `pr-ready.sh`; self-tests `test-pr-preflight.sh`, `test-pr-sync-branch.sh`
- `sync.sh`: keeps every copy identical to this folder

Companion skills: [pr-to-main](../pr-to-main/SKILL.md) ships pending work end to end from a separate worktree; [pr-split](../pr-split/SKILL.md) splits a large branch; [pr-describe](../pr-describe/SKILL.md) writes the PR description.

## How a PR is driven

0. `pr-preflight.sh`: stop at exit 30 (not GitHub, or another host) or 31 (gh not signed in).
1. Open the PR, request the review bot at once, self-review the diff before the first push.
2. `pr-watch.sh --loop <n>`: threads first, then branch state, then CI. Quiet until there is something to act on; exit 17 only means "call it again".
3. Exit 10: `pr-threads.sh <n> --text`, fix everything, push once, reply and resolve.
4. From the 4th bot review (`PR_ROUND_LIMIT`, default 4; exit 16): threads rated **High severity** are still fixed, however many rounds it takes; only lower-severity threads are parked in a backlog doc. The definition is in [MERGE-READINESS](references/MERGE-READINESS.md#high-severity).
5. `pr-merge.sh <n>` (add `--admin` only where the user authorized the bypass): two clean polls, merge, verify.
6. `pr-cleanup.sh <worktree> <branch>` after the merge, then `pr-sync-branch.sh <pr-number>` to move the working branch onto the squash-merged default branch (see the squash-merge note in [Merge readiness](./references/MERGE-READINESS.md)).

Never approve your own PR. `--admin` uses rights the account already has; it fails harmlessly otherwise.

## Tuning (environment variables)

| Variable | Default | Meaning |
|---|---|---|
| `PR_ROUND_LIMIT` | 4 | from the Nth bot review, open threads that are not High severity are parked; High ones are always fixed |
| `PR_REVIEW_BOT` | `copilot-pull-request-reviewer` | login of the review bot |
| `PR_BOT_WAIT_SECS` | 600 | how long after a push CLEAN waits for the bot to review the tip (0 disables) |
| `PR_WATCH_MAX_SECS` | 540 | `--loop` returns 17 after this long |
| `PR_MERGE_GAP_SECS` | 30 | gap between the two clean polls of `pr-merge.sh` |

## Keeping copies in sync

ai-cookbook is the only place a skill is edited. Never edit an installed copy: the next sync overwrites it, or, if it is newer, refuses and asks you to port it back.

```bash
bash sync.sh --check   --repo <path-to-repo> --global   # report drift (NEWER = an installed copy was edited)
bash sync.sh --apply   --repo <path-to-repo> --global   # copy; --repo may repeat; --force overwrites NEWER copies
bash sync.sh --shadows --repo <path-to-repo>            # personal or project copies of cookbook skills: IDENTICAL (remove) or OVERRIDE (kept on purpose)
bash test_sync.sh                                       # self-test
```

`--repo` updates `<repo>/tools/pr-review/*.sh` (and `tools/jira/*.py` when the repo uses jira-flow). `--global` installs github-pr-flow, pr-to-main, jira-flow, jira-to-pr and every skill they list in `metadata.requires-skills` into `~/.claude/skills` and `~/.copilot/skills`: use it only on a machine **without TauShell**, because a personal copy wins over the one TauShell serves. Line-end differences are not drift; copies are written with LF. Review the scripts before running them: `pr-cleanup.sh` removes a worktree and local branch, and never deletes unmerged work.
