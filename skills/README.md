# Tool-Neutral Skills and Scripts

Use a skill when you repeat a task, use known inputs, and want the same kind of result each time.

## Portable Skill Format

Each skill is a folder with a `SKILL.md` file. The open [Agent Skills format](https://agentskills.io/) uses `name` and `description` in YAML frontmatter, followed by Markdown instructions. Compatible AI tools can use the same folder.

Keep `SKILL.md` focused on the task, not one AI tool. Avoid tool-specific slash commands and frontmatter fields in the shared instructions. A skill can include scripts and reference files, but list their required programs and operating systems. The instructions should tell the AI tool what to do; scripts should do repeatable work.

## Use from TauShell

[TauShell](https://github.com/ma99us/tau-shell) reads [`tau-shell.yaml`](../tau-shell.yaml) at the repo root; see [TauShell setup](../tools/tau-shell/SETUP.md). Its `skills` list names every skill TauShell offers, so add each new skill there or TauShell cannot see it. TauShell's prompt menu shows one group per `metadata.sdlc-stage`, in the order of that list. Its `presets` list adds prompt presets with a one-line `description`, including the [prompt templates](../knowledge/PROMPT-TEMPLATES.md) (`group: Templates`). TauShell loads the skills into Claude Code and Copilot CLI sessions with `--plugin-dir`, so nothing is copied into `~/.claude` or `~/.copilot`. Skill instructions must refer to sibling files relative to their own folder, never to a fixed home-folder path.

## Install for Personal Use

With TauShell, skip this section: TauShell serves the skills, and a personal copy would hide its updates (see [Install and copies](#install-and-copies)). For the PR and Jira skills, `bash skills/github-pr-flow/sync.sh --apply --global` installs them with every skill they require.

Copy the whole skill folder to the personal skills folder used by your AI tool. The path varies by tool. For example:

- Claude Code: `~/.claude/skills/<skill-name>/`
- GitHub Copilot (VS Code and CLI): `~/.copilot/skills/<skill-name>/`
- OpenCode: `~/.config/opencode/skills/<skill-name>/` or `~/.agents/skills/<skill-name>/`

For any other compatible tool, check its docs for the global skills folder and how to reload skills. Restart or reload the tool after installing. If a tool does not support Agent Skills, adapt only the wrapper; keep the shared instructions and scripts unchanged where possible.

In PowerShell, copy a whole skill folder to the destination used by your tool:

```powershell
$skill = "skills\app-screenshot"
$personalSkills = "$HOME\.claude\skills"
New-Item -ItemType Directory -Force -Path $personalSkills | Out-Null
Copy-Item -Recurse -Path $skill -Destination $personalSkills
```

Change `$personalSkills` to the global skills folder for your AI tool.

### Install Plan Auto-Work for Copilot

From the cookbook root, run:

```powershell
$personalSkills = "$HOME\.copilot\skills"
New-Item -ItemType Directory -Force -Path $personalSkills | Out-Null
Copy-Item -Recurse -Force -Path "skills\plan-auto-work" -Destination $personalSkills
Test-Path "$personalSkills\plan-auto-work\SKILL.md"
```

Verification should return `True`. Reload VS Code or start a new Copilot CLI session, then ask: "Use plan-auto-work to implement the approved plan at docs/plan.md." In VS Code, you can also use `/plan-auto-work` with the plan path. If discovery fails, check the home-folder path and the host's skill settings. See [VS Code Agent Skills](https://code.visualstudio.com/docs/copilot/customization/agent-skills) and [Copilot CLI skills](https://docs.github.com/en/copilot/how-tos/copilot-cli/customize-copilot/create-skills).

## What skills are best for

For a failing build, test or device, use [triage](triage/SKILL.md) with the relevant
log and what you expected to happen. It proposes a check without running it.

Use a skill when:
- You run the same task often
- You keep explaining the same steps to an AI tool
- The task uses known inputs and returns a set format
- You want safe defaults, such as read-only checks first

Do not use a skill when:
- The task is one-off and exploratory
- Inputs change wildly every run
- You still do not know what "good output" looks like

## How Skills Save Time and Tokens

Skills save tokens by keeping long instructions in files instead of repeating them in every chat. The tool reads them when needed.

They save tokens by:
- Replacing repeated prompt text with one short request
- Returning short script output instead of a long explanation
- Avoiding repeat questions about known steps and safety rules
- Keeping instructions in files instead of retyping them each time

## Write the Instructions, Then the Script

1. Write the skill instructions first:
- When to use it
- Required inputs
- Expected output
- Safety rules

2. Implement the script second:
- One command that runs the full task
- Fixed-format output (JSON or one final result line)
- Clear error codes for common failures

3. Add a minimal prompt/command wrapper only if needed.

For the full checklist, see [Writing a portable skill](../knowledge/WRITING-SKILLS.md). For script style, see [PowerShell scripting rules](../tools/powershell/SCRIPTING.md).

## Write a Clear Skill Description

Good descriptions are concrete and match real user phrasing.

Include:
- Example requests that should start the skill (such as "screenshot app window")
- When to use it and when not to
- How to read inputs (such as date format)
- What the result must contain and where to find it
- What to do when it fails

Avoid:
- Vague descriptions like "helps with debugging"
- Missing boundaries with other tools
- Output formats that change run to run

## Recommended folder pattern

```text
skills/
  <skill-name>/
    SKILL.md
    <script>.ps1
    README.md (optional)
```

Keep each skill's files together so you can copy and reuse the whole folder.

## Before You Run a Skill

Before running any skill, verify:
- Required command exists (provider CLI, `adb`, or other required tool)
- Required runtime is available (connected device/app/session)
- Expected result format is known (JSON object or final path line)

## The AI SDLC suite

The skills form one loop: **ticket -> plan -> build -> verify -> ship -> govern**, with Jira and GitHub at its two ends. Each skill does one action; when it needs another skill's action, it links that skill instead of copying its steps. Each `SKILL.md` names its stage in `metadata.sdlc-stage` (`plan`, `build`, `verify`, `ship`, `govern`, `jira`, `util`), and the index below, `tau-shell.yaml` and the workshops are grouped by it.

**Naming.** Names follow the [Agent Skills spec](https://agentskills.io/specification) (lowercase, hyphens, the folder name). Existing names stay; a new skill is named `<domain>-<verb>`; a skill is renamed only when two skills merge. Every `SKILL.md` carries:

```yaml
compatibility: Requires git and GitHub (gh CLI).   # only when it needs more than an AI tool
metadata:
  suite: ai-sdlc
  sdlc-stage: ship
  requires-skills: github-pr-flow, pr-describe       # only when it calls other skills
```

A skill finds the skills it calls next to its own folder (`../<skill>/SKILL.md`) and stops, naming the missing one, before any write. A description that shares trigger words with a sibling ends with "Not for <x> (use <y>)". `pwsh -NoProfile -File skills/docs-sync-audit/scripts/Test-DocsLinks.ps1 -CheckSuite` checks the metadata, the required skills and the order of `tau-shell.yaml`.

**Version control.** There is no "Git" group: pull requests are a hosting-platform feature, not git. `git-commit` and `pre-push` need git only; the PR skills and `jira-to-pr` need GitHub and say so in `compatibility`. A repo on another host sets `vcsHost` (below); `pr-preflight.sh` then stops before any push.

## Repo adapter: `.ai-sdlc.json`

Generic skills read repo-specific rules from one machine-readable file at the repo root, beside `.jira-flow.json`. Every key is optional: without the file or the key, each skill keeps its own default. Values are repo-relative paths or command lines, never URLs to fetch and run. The file has the same trust as `AGENTS.md` (repo instructions, reviewed in PRs): a skill shows any command it takes from it before running it.

| Key | Read by | Value |
|---|---|---|
| `vcsHost` | github-pr-flow (`pr-preflight.sh`), pr-to-main, jira-to-pr, pr-split | `github` (default). Any other value stops the PR skills before a push. |
| `planDocs` | plan-only | Folder for plan documents (default: the path in `AGENTS.md`, else `docs/plans/`, else `.todo/`) |
| `prePushChecks` | pre-push | File with the repo's checks, in the format of a `## Pre-push checks` section |
| `smokeTest` | pre-push | File with the repo's smoke-test routine |
| `mergePlaybook` | github-pr-flow, pr-to-main, jira-to-pr | The repo's PR merge-readiness playbook (default `docs/PR-MERGE-READINESS-PLAYBOOK.md`) |
| `highSeverityExamples` | github-pr-flow | File with the repo's own examples of the six High-severity categories |
| `coverageReport`, `coverageRecipe` | jira-review | The report that lists partly built stories, and how to refresh it |
| `planning` | jira-pi-planning, jira-size | Object: `refresh`, `playbook`, `readiness`, `notesDir`, `sizing`, `sizingCommand`, `capacityPerSprint`, `capacityPerPi`, `developers` (see jira-pi-planning) |

Jira connection, profiles and workflow stay in `.jira-flow.json` (jira-flow's README).

## Install and copies

ai-cookbook is the only place a skill is edited; **never edit an installed copy**. TauShell serves the skills to Copilot CLI and Claude Code. A personal or project copy of a cookbook skill wins over TauShell's, so keep one only when it is intentionally different or unique to that project; remove identical copies. `bash skills/github-pr-flow/sync.sh --shadows --repo <repo>` lists them as `IDENTICAL` (remove) or `OVERRIDE` (kept on purpose). Without TauShell, `sync.sh --apply --global` installs the PR and Jira skills and everything they require; it refuses to overwrite a copy that was edited after the cookbook (port it back first, or `--force`).

## Skill index

| Stage | Skill | Action | Requires | Result |
| --- | --- | --- | --- | --- |
| plan | [plan-only](./plan-only/SKILL.md) | Plan a change without coding | None | Questions one at a time, research, an updated plan document |
| plan | [plan-critique](./plan-critique/SKILL.md) | Attack a finished plan | None | The 5 most serious gaps, each with a fix, written into the plan |
| build | [plan-auto-work](./plan-auto-work/SKILL.md) | Build an approved plan | Approved plan, the repo's checks | Implemented plan, verified work, parked-step report |
| build | [flutter-upgrade](./flutter-upgrade/SKILL.md) | Upgrade Flutter, Dart or pub packages | Flutter/Dart toolchain, repo CI guidance | Upgrade plan and verification report |
| verify | [pre-push](./pre-push/SKILL.md) | Check work before a push | Git, Python 3.8+, the repo's build and test tools | Secrets and leftovers scan, self-review, CI-equivalent tests, smoke test, ready-or-not report |
| verify | [triage](./triage/SKILL.md) | Diagnose a failure from logs | The logs and notes | Ranked hypotheses with evidence and a safe reproduction |
| ship | [git-commit](./git-commit/SKILL.md) | Commit related changes | Git | A Conventional Commits commit; no push |
| ship | [pr-describe](./pr-describe/SKILL.md) | Write a PR description | Git, `gh` | Story, defect or plain PR body from evidence |
| ship | [github-pr-flow](./github-pr-flow/SKILL.md) | Drive one open PR to merge | Git, `gh`, Bash, Python 3 | Green CI, resolved threads (High severity never parked), merged PR, synced branch |
| ship | [pr-split](./pr-split/SKILL.md) | Split a large branch into PRs | Git, `gh`, Bash | An ordered series of small PRs, each passing the checks |
| ship | [pr-to-main](./pr-to-main/SKILL.md) | Ship pending work end to end | Git, `gh`, Bash, Python 3, a background-agent tool | Pending work merged via a PR from a separate worktree; working branch synced |
| govern | [repository-governance](./repository-governance/SKILL.md) | Audit and refactor architecture | Repo instructions and checks | `ARCH-*` findings, then approved, verified refactors and architecture docs |
| govern | [docs-governance](./docs-governance/SKILL.md) | Audit and reconcile documentation | Repo docs and sources | `DOC-*` findings with freshness scores, then approved reconciliation |
| govern | [docs-sync-audit](./docs-sync-audit/SKILL.md) | Check docs against the code | Repo docs and source; `pwsh` for the link check | Read-only drift report (P0-P3) with a link and anchor check |
| govern | [repository-cleanup](./repository-cleanup/SKILL.md) | Clean repo hygiene | Repo instructions and checks | Approved hygiene proposal (git index, artifacts, disk, leftover worktrees and branches), then a verified report |
| jira | [jira-flow](./jira-flow/SKILL.md) | Read and update one Jira issue | Python 3.8+, Jira Server/DC token, `.jira-flow.json` | Digests, history, dry-run-first writes, reviewed batch `apply` |
| jira | [jira-to-pr](./jira-to-pr/SKILL.md) | Deliver one Jira issue as a merged PR | jira-flow, plan and PR skills, `gh`, a background-agent tool | Questions, an approved plan, a merged cross-linked PR, the issue moved on |
| jira | [jira-review](./jira-review/SKILL.md) | Decide the status of partly built stories | jira-flow | One card per story; the owner's status and comment applied |
| jira | [jira-ac-recheck](./jira-ac-recheck/SKILL.md) | Recheck finished stories after their AC changed | jira-flow | Gap comments and AC rewrites after one batch approval; a table for managers |
| jira | [jira-size](./jira-size/SKILL.md) | Size stories | jira-flow, the repo's sizing source | Approved Story Points written through `apply` |
| jira | [jira-pi-planning](./jira-pi-planning/SKILL.md) | Plan and rebalance PIs and sprints | jira-flow, jira-size | Approved moves applied, a dated planning note |
| util | [app-screenshot](./app-screenshot/SKILL.md) | Capture the running app | Windows; `adb` for Android | Final stdout line is the PNG path |
| util | [plain-language](./plain-language/SKILL.md) | Restate a reply in plain words | None | The last reply in plain words, facts unchanged |
| util | [copilot-quota-forecast](./copilot-quota-forecast/SKILL.md) | Forecast quota burn | Windows, an authenticated provider CLI (`gh`) | Single JSON object |

### Renamed and retired skills

| Old name or part | Now | Since |
| --- | --- | --- |
| `windows-screenshot`, `android-screenshot` | `app-screenshot` (one skill, both targets) | 2026-12-10 |
| github-pr-flow's split mode (`SPLIT-LARGE-BRANCH.md`) | `pr-split` | 2026-12-10 |
| repository-governance docs-00, docs-01, docs-02 | `docs-governance` | 2026-12-10 |
| jira-to-pr's PR body templates | `pr-describe` | 2026-12-10 |
| Sizing inside jira-pi-planning | `jira-size` | 2026-12-10 |
| CSMS-only `jira-review`, `jira-ac-recheck`, `jira-pi-planning` | cookbook skills of the same names | 2026-12-10 |

Dated notes and delivered workshop material may still use the old names; read them against this table.

## Quick decision table

| Request type | Use this | Example phrase | Common wrong choice |
| --- | --- | --- | --- |
| Plan a change without coding yet | [plan-only](./plan-only/SKILL.md) | "plan only: add retry handling to the sync job" | Asking for a plan without the rules, then finding code was changed |
| Find gaps in a plan before you approve it | [plan-critique](./plan-critique/SKILL.md) | "Try to break this plan" | Approving a plan whose done criteria nobody can check |
| Implement an approved plan autonomously | [plan-auto-work](./plan-auto-work/SKILL.md) | "Implement the plan end to end" | Starting without an approved plan or silently changing models |
| Upgrade Flutter, Dart, or pub packages | [flutter-upgrade](./flutter-upgrade/SKILL.md) | "Plan a safe Flutter SDK upgrade" | Updating only the obvious SDK pin or sharing credentials in logs |
| Check work before you push or open a PR | [pre-push](./pre-push/SKILL.md) | "Check this before I push" | Pushing first and finding the secret, the broken test or the stale build in review |
| A build, test or device failure | [triage](./triage/SKILL.md) | "Why did this test fail? Here is the log" | Asking for a fix before a reproduction |
| Commit changes | [git-commit](./git-commit/SKILL.md) | "Commit this with a conventional message" | `git add -A` over unrelated changes, or pushing without being asked |
| Write or update a PR description | [pr-describe](./pr-describe/SKILL.md) | "Write the PR description" | A body that claims tests nobody ran |
| Get one open PR merged | [github-pr-flow](./github-pr-flow/SKILL.md) | "Check this PR for merge readiness" | Parking a High-severity finding because the round limit was reached |
| A branch too big for one review | [pr-split](./pr-split/SKILL.md) | "Split this branch into smaller PRs" | Replaying the whole branch history into each PR |
| Ship pending work as a PR and merge it | [pr-to-main](./pr-to-main/SKILL.md) | "Ship this" | Merging main into the working branch after a squash merge |
| Audit architecture or plan systemic refactoring | [repository-governance](./repository-governance/SKILL.md) | "Audit this codebase for duplication and propose a refactor roadmap" | Editing before presenting evidence and getting approval for the concrete scope |
| Audit or clean up project documentation | [docs-governance](./docs-governance/SKILL.md) | "Audit our docs for stale and duplicate content" | Deleting old docs before moving their unique decisions and lessons |
| Check docs against code, commands, and links | [docs-sync-audit](./docs-sync-audit/SKILL.md) | "Are the docs stale after this change?" | `docs-governance`, which decides what to keep or merge, not whether claims are true |
| Clean leftovers, artifacts, or disk | [repository-cleanup](./repository-cleanup/SKILL.md) | "Remove leftover worktrees and merged branches" | Deleting ignored files without inspecting them, or refactoring code under "cleanup" |
| Read or update a Jira issue | [jira-flow](./jira-flow/SKILL.md) | "What does VTA-123 need?" | Pasting whole logs or running writes without the dry run first |
| Implement a Jira story or bug end to end | [jira-to-pr](./jira-to-pr/SKILL.md) | "Implement VTA-123" | Coding before the clarifying questions and plan are approved |
| Decide what partly built stories are | [jira-review](./jira-review/SKILL.md) | "Go through the partial stories one by one" | Moving a story to Done that is only partly built |
| AC changed after stories were finished | [jira-ac-recheck](./jira-ac-recheck/SKILL.md) | "The AC were updated, are our Done stories still done?" | Moving status instead of writing the gap down |
| Size stories | [jira-size](./jira-size/SKILL.md) | "Auto-size PI 5" | Full capability size for work that is already built |
| Plan or rebalance a PI or sprint | [jira-pi-planning](./jira-pi-planning/SKILL.md) | "PI4 is underfilled, rebalance it" | Scheduling host-blocked work |
| Screenshot of a running app | [app-screenshot](./app-screenshot/SKILL.md) | "Capture the Flutter app window" or "Take an Android screenshot" | Browser screenshot tooling for a native app |
| A reply was too dense or full of jargon | [plain-language](./plain-language/SKILL.md) | "I did not follow that, say it in plain English" | Asking for a new, longer answer |
| Quota and burn forecast | [copilot-quota-forecast](./copilot-quota-forecast/SKILL.md) | "Will I run out of quota this month?" | Long ad-hoc prompt without running the forecast script |
| Browser page screenshot | Browser screenshot tool | "Screenshot this web page in the browser" | Do not use `app-screenshot` for browser pages |

## Reusable skill template

Use [TEMPLATE-SKILL.md](./TEMPLATE-SKILL.md) as a starting point for new skills.
It includes required fields, example requests, limits, expected results, error codes, and safety rules.

## Reusing a skill in another repo or tool

To reuse a skill, ask the AI tool to import it and give the path to its folder.

Practical prompt example:
- "Import the skill from C:/path/to/ai-cookbook/skills/app-screenshot into this repo."

Copy/paste starters:
- Same repo: "Import the skill from ./skills/app-screenshot into this repo."
- Another repo: "Import the skill from C:/path/to/other-repo/skills/app-screenshot and adapt only the file paths that need to change."

This saves setup time and keeps the skill's tested requests, results, and safety rules.

## Example skills in this repo

- [Copilot quota forecast example](./copilot-quota-forecast/SKILL.md)
- [App screenshot capture example](./app-screenshot/SKILL.md) (Windows window or Android device)
- [GitHub PR flow](./github-pr-flow/SKILL.md), [PR describe](./pr-describe/SKILL.md), [PR split](./pr-split/SKILL.md) and [PR to main](./pr-to-main/SKILL.md)
- [Jira flow](./jira-flow/SKILL.md), [Jira to PR](./jira-to-pr/SKILL.md), and the Jira batch skills [jira-review](./jira-review/SKILL.md), [jira-ac-recheck](./jira-ac-recheck/SKILL.md), [jira-size](./jira-size/SKILL.md), [jira-pi-planning](./jira-pi-planning/SKILL.md)
- [Pre-push](./pre-push/SKILL.md) and [Docs sync audit](./docs-sync-audit/SKILL.md)
- [Repository cleanup](./repository-cleanup/SKILL.md)
- [Repository governance](./repository-governance/SKILL.md) and [Docs governance](./docs-governance/SKILL.md)
- [Flutter and Dart upgrade](./flutter-upgrade/SKILL.md)
- [Plan auto-work](./plan-auto-work/SKILL.md)

## Example 1: Copilot quota forecast

How it works:
1. Skill runs [forecast.ps1](./copilot-quota-forecast/forecast.ps1).
2. Script uses the provider CLI to get quota data.
3. Script adds local country, holiday, and history data.
4. Script emits one JSON object.
5. Skill turns that JSON into a short report and hides sensitive fields by default.

Why the skill helps:
- No need to repeat the data and report details each time.
- Script gathers the data the same way each time.
- Skill keeps the report short and consistent.

Original files came from:
- `<user-home>/.copilot-quota/`

If it fails:
- If provider CLI call fails, run auth status and re-authenticate (`gh auth status`, `gh auth login` in this example).

## Example 2: App screenshot capture

How it works, Windows window:
1. Skill runs [capture-windows.ps1](./app-screenshot/scripts/capture-windows.ps1) with a title substring.
2. Script finds the visible app window, restores it if minimized, and captures it with `PrintWindow`.
3. Script saves the PNG in a temporary folder and prints the full path as the last line.
4. Skill returns the file path instead of pasting image data into chat.

How it works, Android device or emulator:
1. Skill runs [capture-android.ps1](./app-screenshot/scripts/capture-android.ps1).
2. Script finds a connected adb device or uses the requested device ID, and wakes it to avoid a screensaver or idle-lock image.
3. Script finds the open app, takes the screenshot, copies it to a temporary folder, and prints the path as the last line.

Why the skill helps:
- Avoids repeat fixes for display scaling, window capture and ADB device selection.
- The result is one path line on both targets.
- It does not send the image into chat unless asked.

Source the Windows part was ported from:
- `<other-repo>/.gsd/skills/screenshot/`

If it fails:
- Windows, no window matches: list candidates with `Get-Process | Where-Object MainWindowTitle | Select-Object Id,ProcessName,MainWindowTitle`.
- Android, no device is usable: run `adb devices`. If it says `unauthorized`, accept the USB debugging prompt on the device.

## Example 3: Repository and docs governance

How it works:
1. Pick the skill: [repository-governance](./repository-governance/SKILL.md) for architecture (`code-01` audit -> `code-02` refactoring -> `code-03` docs sync), [docs-governance](./docs-governance/SKILL.md) for documentation (`docs-00` structure -> `docs-01` audit -> `docs-02` reconcile).
2. Skill reads the repository's instructions and the shared governance contract (trust labels, confidence, finding format, freshness score).
3. Audits are read-only and return `ARCH-*` or `DOC-*` findings with evidence and a prioritized plan. The docs audit runs docs-sync-audit for docs-vs-code drift.
4. After you approve finding IDs, the skill applies them in small slices, keeps unique knowledge, and runs the repository's own checks.

Why the skill helps:
- Keeps audits separate from changes, and architecture review separate from feature work and disk cleanup.
- Prevents assumptions about dead code or "old" docs from becoming destructive changes.
- Produces the same report shape every run, so findings can move between sessions and agents.

Rule of thumb:
- If you repeat a workflow three or more times in a week, consider making a skill.
- If a script can return the same JSON or final line each time, use the script from the skill.

