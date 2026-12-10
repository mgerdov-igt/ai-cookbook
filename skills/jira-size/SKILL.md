---
name: jira-size
description: Propose Story Points for unsized Jira stories and write them after the owner approves. Uses the repo's sizing source when it has one (a sizing script's output), sizes already-built work by its remaining close-out work after a code check, snaps to the team's scale, and writes the points through a reviewed apply plan. Use for "size these stories", "auto-size PI 5", "how big is VTA-123", "re-size the built ones". Not for moving stories between sprints or PIs (use jira-pi-planning).
compatibility: Requires Python 3.8+ and a Jira Server/DC token (jira-flow).
metadata:
  suite: ai-sdlc
  sdlc-stage: jira
  requires-skills: jira-flow
---

# Size Jira stories

Sizes are pre-estimates for grooming; say so in every summary. The owner approves before any point is written.
Tool: `jira.py` from [jira-flow](../jira-flow/SKILL.md). Built-or-not judgement: [STORY-VERDICT](../jira-flow/references/STORY-VERDICT.md).

## Inputs

- The stories: keys, or a JQL (for example `project = <P> AND fixVersion = "<version>" AND "Story Points" is EMPTY`).
- The repo's sizing source, from `.ai-sdlc.json` `planning`: `sizingCommand` (a command line that refreshes it; show it before running it) and `sizing` (the file it writes, with points per story). No source: size by judgement and say so per story.
- The points field: the story profile's `points` field in `.jira-flow.json` (default "Story Points").

## Steps

1. **List the stories** (`jira.py search "<jql>"`). Skip other teams' dependency stories (for example `[Dependency][Out]` in the summary): they are not this team's load.
2. **Base size** per story from the sizing source; note any story it lacks.
3. **Close-out check.** For each story whose capability may already exist, look at the code and tests (STORY-VERDICT evidence rules). Built work is sized by what is left: tests, docs, a missing AC, live-host proof (often 1 to 3). Name each override and its evidence.
4. **Snap** to the team's scale (Fibonacci 1, 2, 3, 5, 8, 13 unless the repo says otherwise); flag anything at 13 or above as a split candidate.
5. **Summary first, no writes:** key, title, base size, proposed points, method (source / close-out / judgement), one line why; totals per fix version and per assignee. Ask the owner to approve or edit the list in one answer.
6. **Write through apply:**
   ```bash
   jira.py draft-plan <KEY1> <KEY2> --field "Story Points" --out .jira-flow/size-plan.json
   ```
   Set each `to` to the approved points (a number), then `jira.py apply .jira-flow/size-plan.json` (dry run) and, after the OK, `--allow-write --yes`. Other people's stories only with the owner's per-ticket OK (`"forceOwner": true`).
7. **Report** the written points and the totals; `jira.py history --by me --md --since <start>` gives the table for managers.
