---
name: pr-split
description: Split one large branch into a series of smaller GitHub pull requests that each pass the repo's checks, without changing behavior and without touching the user's working branch. Measure the branch, plan the PR order (shared code first, code with its tests), build each PR in its own worktree from the target branch, and land them one by one. Use for "split this branch", "this PR is too big", "break this into smaller PRs". Not for getting one existing PR to merge (use github-pr-flow), and not for shipping pending work as one PR (use pr-to-main).
compatibility: Requires git and GitHub (gh CLI); Bash for the github-pr-flow scripts.
metadata:
  suite: ai-sdlc
  sdlc-stage: ship
  requires-skills: github-pr-flow, pr-describe
---

# Split a large branch into PRs

Follow [the split guide](references/SPLIT-LARGE-BRANCH.md). It measures the branch, plans the PRs, creates each one from the target branch in a separate worktree, and lands them in order.

- Each PR's description: [pr-describe](../pr-describe/SKILL.md).
- Each PR to merge: [github-pr-flow](../github-pr-flow/SKILL.md) (its preflight first, then merge readiness).
- If a skill listed in `requires-skills` is not installed next to this one, stop and name it before any push.

Read the repo's `AGENTS.md`, contribution guide and CI workflow first; its rules win. Never switch, reset or stash the user's working branch.
