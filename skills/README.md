# Tool-Neutral Skills and Scripts

Use a skill when you repeat a task, use known inputs, and want the same kind of result each time.

## Portable Skill Format

Each skill is a folder with a `SKILL.md` file. The open [Agent Skills format](https://agentskills.io/) uses `name` and `description` in YAML frontmatter, followed by Markdown instructions. Compatible AI tools can use the same folder.

Keep `SKILL.md` focused on the task, not one AI tool. Avoid tool-specific slash commands and frontmatter fields in the shared instructions. A skill can include scripts and reference files, but list their required programs and operating systems. The instructions should tell the AI tool what to do; scripts should do repeatable work.

## Use from TauShell

[TauShell](https://github.com/ma99us/tau-shell) reads [`tau-shell.yaml`](../tau-shell.yaml) at the repo root; see [TauShell setup](../tools/tau-shell/SETUP.md). Its `skills` list names every skill TauShell offers, so add each new skill there or TauShell cannot see it. Its `presets` list adds prompt presets, including the [prompt templates](../knowledge/PROMPT-TEMPLATES.md). TauShell loads the skills into Claude Code and Copilot CLI sessions with `--plugin-dir`, so nothing is copied into `~/.claude` or `~/.copilot`. Skill instructions must refer to sibling files relative to their own folder, never to a fixed home-folder path.

## Install for Personal Use

Copy the whole skill folder to the personal skills folder used by your AI tool. The path varies by tool. For example:

- Claude Code: `~/.claude/skills/<skill-name>/`
- GitHub Copilot (VS Code and CLI): `~/.copilot/skills/<skill-name>/`
- OpenCode: `~/.config/opencode/skills/<skill-name>/` or `~/.agents/skills/<skill-name>/`

For any other compatible tool, check its docs for the global skills folder and how to reload skills. Restart or reload the tool after installing. If a tool does not support Agent Skills, adapt only the wrapper; keep the shared instructions and scripts unchanged where possible.

In PowerShell, copy a whole skill folder to the destination used by your tool:

```powershell
$skill = "skills\windows-screenshot"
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

## Skill index

| Skill | Platform | Requires | Result |
| --- | --- | --- | --- |
| [copilot-quota-forecast](./copilot-quota-forecast/SKILL.md) | Windows | authenticated provider CLI (`gh` in this example) | Single JSON object |
| [windows-screenshot](./windows-screenshot/SKILL.md) | Windows | desktop app window | Final stdout line is PNG path |
| [android-screenshot](./android-screenshot/SKILL.md) | Android device/emulator + Windows host | `adb`, connected device | Final stdout line is PNG path |
| [github-pr-flow](./github-pr-flow/SKILL.md) | Windows, macOS, Linux | Git, `gh`, Bash, Python 3 | PR readiness verdict or ordered PR-splitting workflow |
| [pr-to-main](./pr-to-main/SKILL.md) | Any git repo with a GitHub remote | Git, `gh`, Bash, Python 3, a background-agent tool | Pending work landed on the default branch via a PR, from a separate worktree |
| [jira-flow](./jira-flow/SKILL.md) | Windows, macOS, Linux | Python 3.8+, Jira Server/DC personal access token, repo `.jira-flow.json` | Compact issue digests (logs reduced), dry-run-first comments, links and workflow walks |
| [jira-to-pr](./jira-to-pr/SKILL.md) | Any git repo with a GitHub remote | `jira-flow`, `github-pr-flow`, Git, `gh`, a background-agent tool | One Jira story or bug taken through questions and an approved plan to a merged, cross-linked PR |
| [repository-cleanup](./repository-cleanup/SKILL.md) | Any repository and supported OS | Repository instructions and local verification tools | Approved cleanup proposal, then verified change report |
| [repository-governance](./repository-governance/SKILL.md) | Any repository and supported OS | Repository instructions, code and docs access, and local verification tools | Read-only architecture or docs audit with `ARCH-*`/`DOC-*` findings, then approved, verified refactors or doc reconciliation |
| [flutter-upgrade](./flutter-upgrade/SKILL.md) | Flutter/Dart projects | Flutter/Dart toolchain, package manager, repository CI guidance | Upgrade plan and verification report |
| [plan-auto-work](./plan-auto-work/SKILL.md) | Any repository and supported OS | Approved plan and repository verification tools | Implemented plan, verified work, and parked-step report |
| [plain-language](./plain-language/SKILL.md) | Any AI tool and OS | None | The last reply restated in plain words, with paths, commands, and numbers unchanged |
| [docs-sync-audit](./docs-sync-audit/SKILL.md) | Any repository; link check needs PowerShell 7 | Repository docs and source, `pwsh` | Read-only docs drift report with P0-P3 findings and a link and anchor check |
| [git-commit](./git-commit/SKILL.md) | Any git repository | Git | Related changes staged and committed with a Conventional Commits message; no push |
| [plan-only](./plan-only/SKILL.md) | Any AI tool and OS | None | Planning with no code changes: one question at a time, research, and an updated plan document |
| [plan-critique](./plan-critique/SKILL.md) | Any AI tool and OS | None | The 5 most serious gaps in a finished plan, each with a fix, and the plan updated before approval |
| [pre-push](./pre-push/SKILL.md) | Any git repository | Git, Python 3.8+, the repo's own build and test tools | Branch scanned for secrets and leftovers, diff self-reviewed, CI-equivalent tests run, unexpected failures compared with the default branch, fresh-build smoke test, and a ready-or-not report; no commit or push |

## Quick decision table

| Request type | Use this | Example phrase | Common wrong choice |
| --- | --- | --- | --- |
| Quota and burn forecast | [copilot-quota-forecast](./copilot-quota-forecast/SKILL.md) | "Will I run out of quota this month?" | Long ad-hoc prompt without running the forecast script |
| Screenshot of native Windows app | [windows-screenshot](./windows-screenshot/SKILL.md) | "Capture a screenshot of the Flutter app window" | Browser screenshot tooling for non-browser native app windows |
| Screenshot of connected Android device app | [android-screenshot](./android-screenshot/SKILL.md) | "Take screenshot from connected Android phone" | `windows-screenshot` when target is Android device/emulator |
| Prepare or split GitHub PRs | [github-pr-flow](./github-pr-flow/SKILL.md) | "Check this PR for merge readiness" | Running cleanup before verifying the PR merged |
| Read or update a Jira issue | [jira-flow](./jira-flow/SKILL.md) | "What does VTA-123 need?" | Pasting whole logs or running writes without the dry run first |
| Implement a Jira story or bug end to end | [jira-to-pr](./jira-to-pr/SKILL.md) | "Implement VTA-123" | Coding before the clarifying questions and plan are approved |
| Plan or perform repository cleanup | [repository-cleanup](./repository-cleanup/SKILL.md) | "Propose a safe cleanup pass" | Deleting ignored files without inspecting them |
| Audit architecture or plan systemic refactoring | [repository-governance](./repository-governance/SKILL.md) | "Audit this codebase for duplication and propose a refactor roadmap" | Editing before presenting evidence and getting approval for the concrete scope |
| Audit or clean up project documentation | [repository-governance](./repository-governance/SKILL.md) | "Audit our docs for stale and duplicate content" | Deleting old docs before moving their unique decisions and lessons |
| Upgrade Flutter, Dart, or pub packages | [flutter-upgrade](./flutter-upgrade/SKILL.md) | "Plan a safe Flutter SDK upgrade" | Updating only the obvious SDK pin or sharing credentials in logs |
| Implement an approved plan autonomously | [plan-auto-work](./plan-auto-work/SKILL.md) | "Implement the plan end to end" | Starting without an approved plan or silently changing models |
| A reply was too dense or full of jargon | [plain-language](./plain-language/SKILL.md) | "I did not follow that, say it in plain English" | Asking for a new, longer answer |
| Check docs against code, commands, and links | [docs-sync-audit](./docs-sync-audit/SKILL.md) | "Are the docs stale after this change?" | `repository-governance`, which decides what to keep or merge, not whether claims are true |
| Commit changes | [git-commit](./git-commit/SKILL.md) | "Commit this with a conventional message" | `git add -A` over unrelated changes, or pushing without being asked |
| Plan a change without coding yet | [plan-only](./plan-only/SKILL.md) | "plan only: add retry handling to the sync job" | Asking for a plan without the rules, then finding code was changed |
| Find gaps in a plan before you approve it | [plan-critique](./plan-critique/SKILL.md) | "Try to break this plan" | Approving a plan whose done criteria nobody can check |
| Check work before you push or open a PR | [pre-push](./pre-push/SKILL.md) | "Check this before I push" | Pushing first and finding the secret, the broken test or the stale build in review |
| Browser page screenshot | Browser screenshot tool | "Screenshot this web page in the browser" | Do not use `windows-screenshot` for browser pages |

## Reusable skill template

Use [TEMPLATE-SKILL.md](./TEMPLATE-SKILL.md) as a starting point for new skills.
It includes required fields, example requests, limits, expected results, error codes, and safety rules.

## Reusing a skill in another repo or tool

To reuse a skill, ask the AI tool to import it and give the path to its folder.

Practical prompt example:
- "Import the skill from C:/path/to/ai-cookbook/skills/windows-screenshot into this repo."

Copy/paste starters:
- Same repo: "Import the skill from ./skills/windows-screenshot into this repo."
- Another repo: "Import the skill from C:/path/to/other-repo/skills/android-screenshot and adapt only the file paths that need to change."

This saves setup time and keeps the skill's tested requests, results, and safety rules.

## Example skills in this repo

- [Copilot quota forecast example](./copilot-quota-forecast/SKILL.md)
- [Windows screenshot capture example](./windows-screenshot/SKILL.md)
- [Android screenshot capture example](./android-screenshot/SKILL.md)
- [GitHub PR flow](./github-pr-flow/SKILL.md)
- [Jira flow](./jira-flow/SKILL.md) and [Jira to PR](./jira-to-pr/SKILL.md)
- [Repository cleanup](./repository-cleanup/SKILL.md)
- [Repository governance](./repository-governance/SKILL.md)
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

## Example 2: Windows screenshot capture

How it works:
1. Skill runs [capture.ps1](./windows-screenshot/capture.ps1) with a title substring.
2. Script finds the visible app window, restores it if minimized, and captures it with `PrintWindow`.
3. Script saves the PNG in a temporary folder and prints the full path as the last line.
4. Skill returns the file path instead of pasting image data into chat.

Why the skill helps:
- Avoids repeat fixes for display scaling and window capture.
- The result is one path line.
- It does not send the image into chat unless asked.

Source this was ported from:
- `<other-repo>/.gsd/skills/screenshot/`

If it fails:
- If no window matches, list candidates with `Get-Process | Where-Object MainWindowTitle | Select-Object Id,ProcessName,MainWindowTitle`.

## Example 3: Android screenshot capture

How it works:
1. Skill runs [capture.ps1](./android-screenshot/capture.ps1).
2. Script finds a connected adb device or uses the requested device ID.
3. Script wakes device to avoid screensaver/idle lock visual state.
4. Script finds the open app and uses its name in the output file.
5. Script takes the screenshot, copies it to a temporary folder, and prints the path as the last line.

Why the skill helps:
- Saves the repeated adb steps in one place.
- Returns one path line, like windows-screenshot.
- Avoids repeating device-selection and command fixes.

If it fails:
- If no device is usable, run `adb devices`. If it says `unauthorized`, accept the USB debugging prompt on the device.

## Example 4: Repository governance

How it works:
1. Skill picks one workflow. The names show the run order: `code-01` audit -> `code-02` refactoring -> `code-03` docs sync, and `docs-00` structure -> `docs-01` audit -> `docs-02` reconcile.
2. Skill reads the repository's instructions and the shared governance contract (trust labels, confidence, finding format, freshness score).
3. Audits are read-only and return `ARCH-*` or `DOC-*` findings with evidence and a prioritized plan.
4. After you approve finding IDs, the skill applies them in small slices, keeps unique knowledge, and runs the repository's own checks.

Why the skill helps:
- Keeps audits separate from changes, and architecture review separate from feature work and disk cleanup.
- Prevents assumptions about dead code or "old" docs from becoming destructive changes.
- Produces the same report shape every run, so findings can move between sessions and agents.

Rule of thumb:
- If you repeat a workflow three or more times in a week, consider making a skill.
- If a script can return the same JSON or final line each time, use the script from the skill.

