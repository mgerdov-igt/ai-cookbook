---
name: pr-describe
description: Write or update a pull request description from the branch diff, its commits and, when there is one, a ticket digest and approved plan. Picks the story template (acceptance criteria table with evidence), the defect template (root cause, fix, regression test, log evidence, risk) or the plain template, fills it only with facts from the diff, commits and test output, and sets it with gh pr create/edit --body-file. Use for "write the PR description", "update the PR body", "describe this PR", or when pr-to-main, jira-to-pr or pr-split open a PR. Not for shipping or merging a PR (use pr-to-main or github-pr-flow).
compatibility: Requires git and GitHub (gh CLI).
metadata:
  suite: ai-sdlc
  sdlc-stage: ship
---

# Describe a pull request

The PR body is the source of truth for reviewers. Write it from evidence; never claim a test, a result or an AC you did not see.

## Inputs

1. **The change:** `git log --oneline <base>..HEAD` and `git diff --stat <base>...HEAD`, then the diff of the files that matter. `<base>` is the PR's base branch (default branch: `git symbolic-ref refs/remotes/origin/HEAD`).
2. **The ticket, if any:** a digest file such as `.jira-flow/<KEY>/digest.md` and the approved `plan.md` next to it (jira-to-pr passes their paths). Its profile decides the template: `story` -> story, `defect` -> defect.
3. **Test evidence:** the commands run and their results from this session or the caller's report. No evidence: write "not run" rather than invent it.

## Title

`<KEY>: <summary>` when there is a ticket key, else a short imperative summary of the change. Keep the repo's own title convention if its `AGENTS.md` or contribution guide names one.

## Templates

**Story** (requirements are acceptance criteria):

```markdown
Jira: [<KEY>](<url>/browse/<KEY>) - <summary>

## Acceptance criteria
| AC | Status | Evidence |
|---|---|---|
| AC1 <short> | MET | `path/to/test` "test name"; screenshot/log |

## Changes
- <one line per logical change>

## Testing
<commands run and results>
```

**Defect** (requirements are repro steps and an expected result):

```markdown
Jira: [<KEY>](<url>/browse/<KEY>) - <summary>

## Root cause
## Fix
## Regression test
<test name>: failed before the fix (<commit>), passes after.
## Log evidence
<reduced-log lines with @L numbers>
## Risk
```

**Plain** (no ticket):

```markdown
## Summary
<what and why, two or three sentences>

## Changes
- <one line per logical change>

## Testing
<commands run and results>

## Risk
<what could regress, or "low: docs only">
```

Status values in the AC table: MET, PARTIAL, NOT MET, each with evidence (a test, a file, a screenshot). A PARTIAL or NOT MET row says what is missing.

## Write it

1. Write the body to a temp file (`$TEMP/pr-describe-<branch>.md`), never into the repo.
2. New PR: `gh pr create --base <base> --title "<title>" --body-file <file>`. Existing PR: `gh pr edit <n> --body-file <file>`.
3. Later changes (a review round, a new test): edit the body again; do not add PR comments for it.
4. Parked review items, if any, go under `## Known issues (parked after N review rounds)` (github-pr-flow's merge readiness).
