# Make One PR Ready

For an existing GitHub PR. The repo's own rules come first: its CI workflow defines the checks, its branch rules define required reviews and the merge method, its contributor guide lists protected files.

Scripts below live in `<scripts>` (the repo's `tools/pr-review/` or this skill's `scripts/`). Run them with `bash`.

## 1. Orient and open the review early

- Run `bash <scripts>/pr-preflight.sh` before the first push or PR write. Exit 30 (the repo is not on GitHub, or the remote is on another host) or 31 (`gh` is not signed in to that host) stops the work: say what is missing, write nothing.
- Read the PR diff and the repo's CI workflow; note the exact lint, test and build commands.
- Request the review bot **at once**: `gh pr edit <n> --add-reviewer "@copilot"`. It reviews in parallel with CI, so do not wait for it before anything else; `pr-watch.sh` will not report CLEAN until the bot has looked at the current tip (or `PR_BOT_WAIT_SECS`, default 600, has passed).
- The bot can be active yet invisible in `reviewRequests` (Copilot posts as `copilot-pull-request-reviewer`). Judge it from `gh api repos/<owner>/<repo>/pulls/<n>/reviews`, never from an empty requested-reviewer list.
- Run a local self-review of the diff **before the first push** (a review agent, or read it yourself for regressions, missing consumers, resource cleanup, error paths). Every finding caught here is a bot round and a CI cycle saved.

## 2. Fix CI

Reproduce failures locally with CI's own command. Classify each failure:

- **Caused by this PR:** fix it.
- **Pre-existing** (same on the base branch): record it in a backlog doc; do not rewrite unrelated logic to hide it. A small additive shim is fine if it unblocks compilation.
- **Real bug or unclear contract:** ask the user before a larger change.

Never touch a protected contract to make a check pass. Run the full suite CI runs, not only the touched package.

## 3. The loop

```bash
bash <scripts>/pr-watch.sh --loop <n>      # blocks; prints only when the status changes
```

It checks, in order: unresolved review threads, branch state (a BEHIND branch is updated for you; DIRTY is reported), then CI on the current tip. Never write your own wait loop and never wait on CI alone.

| Exit | Meaning | Do |
|---|---|---|
| 10 | threads open (CI already cancelled) | handle threads, push, call the loop again |
| 11 | branch was behind, updated | call the loop again |
| 12 | DIRTY: conflict with base | merge the base in the PR's worktree, test, push |
| 13 | CI failed on the tip | read the failing log, fix, push |
| 14/15 | still waiting | (the loop keeps waiting) |
| 17 | 9 minutes passed, nothing to act on | call the loop again |
| 16 | ROUND LIMIT: fix the High threads, park the rest | see below |
| 0 | CLEAN (one poll) | `pr-merge.sh` |

### Handling threads (exit 10)

1. `bash <scripts>/pr-threads.sh <n> --text`: ids, location and the full finding for every open thread, in one call.
2. Decide each: regression (fix), real but pre-existing (backlog entry), or false positive (evidence). Reproduce the claim; do not rubber-stamp or dismiss.
3. **Fix all of them, validate, and push once** (one commit per round). Pushing per thread multiplies CI runs.
4. Reply with evidence: `pr-reply.sh <n> <comment-id> "<text>"` (or `--file`). Then `pr-resolve.sh <thread-id>...` (several ids per call).
5. Call the loop again. A push invalidates earlier readiness.

Cancel superseded CI before the push (`pr-watch.sh --cancel-ci <n>`; the loop already does it on exit 10). CI restarts by itself; never cancel the review bot's own run.

### Round limit: High threads are never parked (exit 16)

A round is one submitted review by the bot; `pr-watch.sh` prints `round=N/4` (`PR_ROUND_LIMIT` changes it). Reviews 1 to 3 are fixed.

From the Nth bot review (default 4) with threads open, run `pr-threads.sh <n> --text` and rate every open thread High or not High (next section).

- **(a) Any High thread open: the limit does not apply.** Fix all the High threads (and the cheap others), validate locally, push once, reply with evidence, resolve, and loop again, for as many rounds as it takes, until a bot review of the tip leaves no unresolved High thread. A later round that raises a new High thread puts you back here.
- **(b) Only lower-severity threads open: park, do not chase.** Do not fix them, do not start another round, do not cancel CI. For each thread add an entry to `docs/backlog/<topic>-known-issues.md` (thread link, file, finding, failure scenario, severity, suggested fix); push that one documentation commit; reply with the link and resolve; list the parked items in the PR description under "Known issues (parked after N review rounds)"; then loop and merge.

### High severity

This is the only thing that overrides the round limit, and the one definition every PR skill uses (pr-to-main and jira-to-pr link here). A thread is High when, as written, it can:

1. produce a wrong or lost business record (a transaction, payment, balance, ledger or audit entry), or let money or value go unrecorded;
2. corrupt or lose stored data, or break an upgrade or restart;
3. open a security hole or bypass a permission check;
4. crash or hang the application or a core user flow, or leave a state the user cannot leave (a stuck screen, a blocked sign-off);
5. break a protected contract, or ship behaviour that contradicts a settled decision in the plan or docs;
6. or the reviewer itself labels it High, Critical or Blocker.

Style, naming, docs wording, test-only gaps, performance without a user-visible effect and speculative "could" findings with no concrete failure scenario are not High. When unsure, re-read the thread's failure scenario against the code: if you can state a concrete input that leads to one of the six outcomes, it is High. Record the High / not High rating of each thread in the reply you post.

A repo names its own examples (its records, flows and contracts) in the file its `.ai-sdlc.json` key `highSeverityExamples` points to; read it when present. The examples add detail, never a seventh category.

## 4. Merge

```bash
bash <scripts>/pr-merge.sh <n>             # add --admin only where the user authorized the bypass
```

It requires two CLEAN polls 30 seconds apart, refuses CHANGES_REQUESTED (exit 21), picks the allowed merge method, makes at most two attempts, and confirms the PR is MERGED from GitHub (not from `gh`'s exit status). Exit 20 means not merged: read `mergeStateStatus` (BEHIND, DIRTY, missing required check) instead of retrying.

An empty check list after a push is not green. A merge into the base leaves every other open PR behind: `pr-update-branch.sh --all`.

`pr-ready.sh <n>` is a one-shot check; it is not part of the normal flow.

## 5. Approval and bypass

- **Never approve your own PR.** GitHub blocks it at the platform level; no flag changes that.
- **No bypass authorized (default):** if a required human approval is missing, stop and report who must approve.
- **Bypass authorized by the user and permitted by the repo:** run `pr-merge.sh <n> --admin`. Handing back a green, fully-resolved PR blocked only on `REVIEW_REQUIRED` is an incomplete task. Ask once, record the answer, do not re-ask on later PRs in the same repo.
- `--admin` grants nothing new, it uses rights the account already has; a `write` permission reading does not prove it will fail, so try it. It is intermittent: `pr-merge.sh` already re-verifies and retries once. It never replaces §2 to §4.

## 6. Report

PR link, checks run, thread status (and anything parked), merge result, known gaps. Clean up a PR worktree with `pr-cleanup.sh <worktree> <branch>` only after the merge; it never discards a file it cannot prove is already on the default branch. Then sync the working branch with `pr-sync-branch.sh <pr-number>` (next section).

## 7. After a squash merge: sync the working branch by MOVING it, not merging

A repo that allows squash merges only (check: `gh api repos/:owner/:repo --jq .allow_merge_commit` is false) turns every PR into ONE new commit with a new id. Two things follow, and both bite a long-lived working branch such as `develop`:

- The branch keeps the original commits, so git reports "N ahead, M behind" for content that is the same.
- Review-round fixes land on the PR branch and the default branch only. The working branch still holds the pre-fix version.

`git merge origin/<default>` into the working branch cannot tell the squash equals those commits. It conflicts on every file both sides touched, keeps both versions of anything it cannot reconcile, and adds a merge commit. Doing it ten times produced a branch 300 commits "ahead" with the same content.

The cure is `bash scripts/pr-sync-branch.sh <pr-number>`:

| The working branch has | The script does |
|---|---|
| nothing newer than the shipped commits | `reset --hard origin/<default>` |
| newer commits on top of them | `rebase --onto origin/<default> <last shipped commit> <branch>`: the old copies drop out, main's version (review fixes included) is kept, only the newer commits remain |

Always `--dry-run` first: it prints the commits that will leave the branch (they must all be ones the PR shipped) and the ones that stay. Pushing the rewritten branch needs `--force-with-lease` and the owner's OK (`--push`); the lease is pinned to the remote tip the script saw, so a teammate's push in between makes it refuse. Never the default branch.

Keep the branch from drifting in the first place: ship small and oldest-first, do review fixes only on the PR branch, and keep other work off files that are in review.

### Recovering a drifted working branch

When the working branch is already far from the default branch (many commits, same content under different ids, plus some work that never shipped), do not hand-merge into it:

1. `git worktree add --detach <tmp> origin/<default>`, then `git merge --no-commit --no-ff <working-branch>` there. A 3-way merge keeps the default branch's newer files and only adds what the working branch alone has. Read the conflict list: they are files both sides changed.
2. Resolve each conflict on its merits. When a whole area has a newer design on the default branch (a rewritten page), take the default branch's version of that area and say so; never mix halves.
3. Run the tests of every package the merge touched, in that scratch tree. A test that fails there and not on the default branch is the merge's doing: fix it in the scratch tree.
4. Take the resulting TREE and commit it on top of `origin/<default>` as one or two real commits (`git commit-tree <tree> -p origin/<default>`). The working branch then equals the default branch plus exactly the unshipped work.
5. Keep backup refs of the old local and remote tips (`git branch backup/<name>-before-sync <sha>`), then `git push --force-with-lease=<branch>:<old-remote-sha> origin <branch>` (owner's OK required).
