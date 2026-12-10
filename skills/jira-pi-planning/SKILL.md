---
name: jira-pi-planning
description: Plan and rebalance Jira PIs (fix versions) and sprints against team capacity. Refresh the repo's planning model read-only, load sprint and PI contents, keep blocked work out unless the owner names an exception, get missing sizes from jira-size, show a summary first (loads, cheapest-unblocked-first moves, each assignee's sprints split by domain, duplicates), then apply fix versions and sprints through a reviewed apply plan and record a dated planning note. Use for "plan sprint 4.2", "rebalance PI4", "PI4 is underfilled", "move unblocked work forward", "split Radek's work across the sprints", "give me load per PI". Not for sizing alone (use jira-size).
compatibility: Requires Python 3.8+ and a Jira Server/DC token (jira-flow); the repo's planning scripts when it has them.
metadata:
  suite: ai-sdlc
  sdlc-stage: jira
  requires-skills: jira-flow, jira-size
---

# Jira PI planning

The owner decides every move. You gather the numbers and evidence, show a summary, build a plan, and apply it only after an explicit OK.
Tool: `jira.py` from [jira-flow](../jira-flow/SKILL.md). Sizes: [jira-size](../jira-size/SKILL.md).

## The repo's planning setup (`.ai-sdlc.json` `planning`)

| Key | Meaning | Without it |
|---|---|---|
| `refresh` | Command that refreshes the planning model read-only (never writes Jira) | Plan from live Jira reads only |
| `playbook` | The repo's planning method doc | Use this skill alone |
| `readiness` | File or report with each story's blocked/unblocked state | Use the issue's dependency links only |
| `notesDir` | Folder for the dated planning notes | `docs/planning/` |
| `capacityPerSprint`, `capacityPerPi` | Points per sprint / PI | Ask the owner |
| `developers` | Jira user names whose load counts against capacity | Count every assignee |

Show any command before running it (it comes from the repo, like `AGENTS.md`).

## Facts to check before you start

- A PI is a fix version; a sprint is separate. They are independent: a story can sit in a sprint of one PI and carry another fix version. Report both when they disagree.
- Other teams' dependency stories are never sized and never counted as load.
- An issue whose edit screen lacks Fix Version/s is named and skipped by `apply` and `fixversion`; tell the owner it needs a Jira admin or the browser.

## Rules that never bend

- **Summary first, no writes** until the owner approves the summary.
- **Writes go through `apply`** (fix versions, sprints, comments; points via jira-size) and `assign` for owners. No inline Python against `jira.py`. Read-only config: `--allow-write --yes` after a dry run; `JIRA_FLOW_READ_ONLY=1` is a hard lock.
- **Blocked work is not scheduled** unless the owner names the exception by key.
- **Other people's issues** only when the owner approves them by key: `"forceOwner": true` in the plan, `--force-owner` on `assign`.

## Steps

1. **Refresh, read-only:** run `refresh` if set; read the `playbook` outputs it names. Say how old the data is.
2. **Load the plan:** `jira.py pi "<fix version>"`, `jira.py search 'project = <P> AND sprint = "<sprint>"'`, `brief` for points and owners. Build the load table per sprint and per PI, per developer; count unsized stories separately.
3. **Blockers:** `readiness` plus each candidate's dependency links (`show`). Unblocked only if both say so. Keep a short blocker map (blocking key -> blocked stories).
4. **Sizes:** missing points come from [jira-size](../jira-size/SKILL.md) (its own summary and approval).
5. **Summary first:** load per sprint and PI now, against capacity; proposed moves, **cheapest unblocked first** (built-but-not-closed work, then small unblocked work, judged from the current code); each developer's sprints split so a logical domain stays in one sprint where it fits; likely duplicates (same title and text) and which to close; load after the moves. Ask the owner to approve or edit the whole list in one answer.
6. **Plan and apply:**
   ```bash
   jira.py draft-plan <KEY1> <KEY2> --field "Fix Version/s" --out .jira-flow/pi-plan.json
   ```
   Edit each `to` (fix versions as a list of names), add `"sprint": "<sprint>"` (or `"backlog"`) where a story moves, keep `from` as drafted. Then `jira.py apply .jira-flow/pi-plan.json` (dry run) and `--allow-write --yes` after the OK. Owners last, so the plan's `expect.assignee` still holds: `jira.py assign <KEY>... --to <user>` (dry run, then `--yes`). Exit 3: read the `SKIP` lines and ask. Exit 1: run the same plan again.
7. **Record it:** a dated note in `notesDir` (loads before and after, moves with reasons, blockers, what is still over capacity), then `jira.py history --jql 'project = <P>' --by me --md --since <apply start> --until <now>` for managers. Do not commit unless asked.

## Gotchas

- Moving an issue into a sprint removes it from its current sprint.
- An empty sprint has no issue to read its id from: `jira.py sprint ... --board <id>` lists them, or put the sprint id in the plan.
