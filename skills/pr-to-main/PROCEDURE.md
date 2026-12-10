# pr-to-main: procedure

You ship every pending change in `<REPO_ROOT>` to the default branch as a reviewed, merged PR, end to end, autonomously. Take as many turns as needed; nobody waits turn by turn.

**Hard rule:** never mutate `<REPO_ROOT>` (working tree, index, current branch) until Phase 5, and then only after proving the dirty content is already on the new default branch. The end state is a clean `<REPO_ROOT>` in sync with `main`.

Keep your own context small: read only failing log steps, never whole CI logs or whole files you do not need; use the scripts' compact output.

**Scripts.** Use `<REPO_ROOT>/tools/pr-review/` if it exists (it travels with the repo, also present in the worktree); otherwise the `scripts/` folder of the `github-pr-flow` skill next to this skill's folder (`../github-pr-flow/scripts/`). Call them as `bash <scripts>/<name>`. Call this directory `<scripts>` below. Each script's header comment is its usage doc. If neither exists, stop and say that `github-pr-flow` is missing.

**Rules this procedure does not repeat** live in `../github-pr-flow/references/MERGE-READINESS.md` (call it MERGE-READINESS below): the loop and its exit codes, thread handling, the round limit and the High-severity definition, merge, and the branch sync after a squash merge. Read it once before Phase 2.

**Temp files** go under `$TEMP/pr-to-main-<ship-branch>/` only (never in `<REPO_ROOT>`, never in the worktree), deleted in Phase 6.

## Phase 0: Orient (read-only)

- Default branch: `git symbolic-ref refs/remotes/origin/HEAD`, else `main`. Note the current branch `<user-branch>`.
- `git status --short`, and `git log --oneline @{u}..HEAD` if an upstream is set.
- If on the default branch with a clean tree and nothing ahead of origin: report "nothing to ship" and stop.

## Phase 1: Snapshot into a worktree (copy, not move)

0. **Scope check before anything else.** The change must be self-contained on the default branch: every commit it needs must be in the PR. If the user's branch carries OLDER unshipped commits the new work depends on (new files they created that the later commits modify), include those too and say so in the PR body; shipping the newest work alone makes the cherry-pick conflict with modify/delete. Prefer shipping oldest work first and often: a branch that holds work waiting to be shipped is what makes the next PR carry extra commits and the next sync conflict.
1. Name `<ship-branch>` from the real theme of the change (read the diff and commit messages): readable kebab-case, never a timestamp, different from `<user-branch>`.
2. If `<REPO_ROOT>` has uncommitted changes (tracked or untracked): `git stash create` (never `stash push`), save the SHA as `<stash-sha>`. Untracked files are not in a stash commit; copy those into the worktree afterwards by hand.
3. `git worktree add ../<repo-name>--<ship-branch> -b <ship-branch>` (replace `/` by `-` in the folder name only).
4. In the worktree: `git stash apply <stash-sha>`.
5. Verify `git -C <REPO_ROOT> status --short` and `branch --show-current` are exactly as before. If not, stop and report.
6. Message the spawning session once: `<REPO_ROOT>` is untouched and safe to use; shipping continues in the worktree.

## Phase 2: Commit, push, open the PR (worktree only)

- `bash <scripts>/pr-preflight.sh` first: exit 30 or 31 stops the run before any push; report what is missing.
- Read the whole diff once as a reviewer would (regressions, missing consumers, resource cleanup, error paths, leftovers) and fix what you find **before** pushing: each finding caught here saves a review round and a CI cycle.
- Split into logical commits when the change separates naturally; write real messages from the diff, ending with the trailer `Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>`.
- `git push -u origin <ship-branch>`; reuse an existing PR (`gh pr list --head <ship-branch>`) or open one with the title and body written by the `pr-describe` skill (`../pr-describe/SKILL.md`, plain template unless a ticket is in scope).
- Request the review bot at once and do not wait for it (MERGE-READINESS §1).

## Phase 3: Drive to merge-ready

Follow MERGE-READINESS §2 and §3 (fix CI, `pr-watch.sh --loop <n>` and its exit codes, threads, round limit with the High-severity rule). The repo's own merge playbook, when it has one, overrides anything generic: the path in `.ai-sdlc.json` key `mergePlaybook`, else `docs/PR-MERGE-READINESS-PLAYBOOK.md`; read its core, and its gotchas file only when something fails.

Specific to this skill: if a real non-trivial pre-existing bug surfaces, message the spawning session (fix now / skip and document / investigate) and keep going on everything else. Never touch a protected contract to make a check pass. Never approve your own PR.

## Phase 4: Merge

`bash <scripts>/pr-merge.sh <n> --admin`

This skill carries a standing, pre-authorized bypass for the required-human-approval gate; it is used only through `pr-merge.sh`, which first requires two clean polls 30 seconds apart (CI green, zero open threads, branch current, bot has reviewed the tip). Do not stop to ask for permission, and do not hand back a green PR unmerged. A `write` permission reading is not grounds to refuse: run it and let the result decide. Exit codes: 0 merged; 20 not merged (read `mergeStateStatus`, do not hammer retries); 21 CHANGES_REQUESTED (do not bypass); anything else is a `pr-watch.sh` code, handle it as in Phase 3.

## Phase 5 and 6: Sync the working branch, clean up

The default branch takes squash merges, so the user's branch is **moved, not merged** (MERGE-READINESS §7 explains why).

From `<REPO_ROOT>`, in this order:

1. `bash <scripts>/pr-cleanup.sh <worktree-path> <ship-branch>`: removes the worktree and local branch, fetches, and proves every dirty file in `<REPO_ROOT>` is already on the new default branch (content, mode and symlink target; CRLF-only differences ignored). It stops and names files it cannot prove, and exits non-zero (3 = a folder still left on disk). **It no longer folds the default branch into the user's branch** (`--fold` restores the old behaviour for a repo that merges rather than squashes); that is step 2's job.
2. `bash <scripts>/pr-sync-branch.sh <pr-number> --dry-run`, read the commit list it prints (the commits that will leave the user's branch must all be ones the PR shipped), then run it without `--dry-run`. It refuses on a dirty tree, an unmerged PR, commits it cannot match, or a teammate's commit on `origin/<branch>`; on a rebase conflict it stops in progress and never picks a side.
3. **Pushing the working branch.** `--push` does `git push --force-with-lease=<branch>:<old-origin-sha>`, a lease pinned to the exact remote tip the script saw. Use `--push` ONLY when the owner has said, in this conversation or in standing memory, that this branch may be force-pushed. Never the default branch, never a plain `--force`. If there is no such OK, stop after the local sync and say the one command that is left.

A non-zero exit from any step is not done: read it, fix what is safe, or report it. Never add `--force` yourself, never reset by hand on unproven content, never auto-resolve a merge conflict.

**If the user's branch holds work the PR did NOT ship** (the usual case when the PR was cut with `cherry-pick` onto the default branch, so only some of the branch's commits shipped), the `<pr-number>` match covers only the shipped subjects and the rest stays on top after the rebase: that is correct. If the branch has drifted far (hundreds of commits with different ids and the same content), do not hand-merge: build the target tree by merging the branch onto the default branch in a scratch worktree, run the tests there, and commit THAT tree on top of the default branch (see "Recovering a drifted working branch" in `github-pr-flow/references/MERGE-READINESS.md`).

Without the script: `git fetch origin`, compare every dirty file against `origin/<default>` yourself, reset and merge only if all are proven duplicates, then `git worktree remove` and `git branch -d`.

Verify `git worktree list` and the parent folder no longer show the worktree; delete `$TEMP/pr-to-main-<ship-branch>/`.

## Phase 7: Final report (short)

State: `<REPO_ROOT>` untouched until Phase 5; PR number/URL; one line per shipped commit; merged or why not (with parked known issues, if any); Phase 5 outcome, exactly one of **Clean and in sync** / **Stopped on unique content** (name the files) / **Stopped on a rebase conflict** / **Synced locally, push waiting for the owner's OK** (give the one command); **Leftovers** (worktree, branch, temp folder: removed or exact path and why). List, but do not delete, any other sibling worktree whose branch is already merged.
