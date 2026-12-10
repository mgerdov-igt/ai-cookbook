---
name: jira-review
description: Review partly built Jira stories one by one with the owner and decide their status. For each story show the Jira text, what is built, what is pending and what blocks it; the owner picks keep / ready / done and an optional comment; then apply it. Use for "review the partial Jiras", "go through the stories one by one", "jira review", or after a coverage report refresh. Not for stories whose acceptance criteria changed (use jira-ac-recheck) or for planning sprints (use jira-pi-planning).
compatibility: Requires Python 3.8+ and a Jira Server/DC token (jira-flow).
metadata:
  suite: ai-sdlc
  sdlc-stage: jira
  requires-skills: jira-flow
---

# Jira review (one story at a time)

The owner decides every status move. You gather evidence, show a short card, ask, and apply the answer.
Tool: `jira.py` from [jira-flow](../jira-flow/SKILL.md) (the repo's `tools/jira/jira.py` if present). Verdict and comment rules: [STORY-VERDICT](../jira-flow/references/STORY-VERDICT.md).

## Rules that never bend

- Scope: **Story** issues that are **unassigned or yours** (`jira.py whoami`). Skip other people's issues, epics and descoped ones; list them as "skipped, owned by X".
- Two levels of done come from `.jira-flow.json` `levels`: **ready** (`walk --level ready`) and **done** (`walk --level done --allow-never`, one-way). Never offer done for a story that is only partly built.
- A config `read_only` lock needs `--allow-write` on the one write command, plus `--yes` after a dry run. `JIRA_FLOW_READ_ONLY=1` is a hard lock: stop and say so.

## Steps

1. **Build the queue.** Source: the partly built stories in the coverage report named by the repo's `.ai-sdlc.json` key `coverageReport` (refresh it first with the steps in `coverageRecipe` if it is old). No report: ask the owner for a JQL or a list of keys. Keep Stories only, then ask Jira which are yours or unassigned and not done:
   `jira.py search "key in (<keys>) AND (assignee is EMPTY OR assignee = currentUser())"`.
   Also list, but do not review: stories Jira calls done while the report says partial (a possible gap), and other people's stories.
   Show the queue as a numbered list (key, title, status) and the order you will use (cheap and clear first).
2. **For each story, build the card.** Read `jira.py show <KEY>` (description, AC), the report's row, linked issues, and the code: config, packages, tests, plan docs. Check the code, not only the report.
3. **Show the card** (this shape, short):
   - **KEY - Title** | status | owner | priority
   - **Jira says:** the description and each AC, one line each.
   - **Done:** what is built, with a path or test for each point.
   - **Pending:** what is left, per AC.
   - **Blocked on:** a story key, another team, a decision, or "nothing" (use the dependency stories and Jira links).
   - **My read:** keep / ready / done, one line of why.
   - **Draft comment** (optional, STORY-VERDICT comment rules).
4. **Ask** (AskUserQuestion / ask_user): status = Keep / Ready / Done (your recommendation first and marked), and comment = Post the draft / Skip. One story per question, never batched, so the owner can stop at any time.
5. **Apply the answer at once.**
   - Status: dry run `jira.py walk <KEY> --level ready` (or `--level done --allow-never`), then the same with `--allow-write --yes`. Check with `brief <KEY>`.
   - Comment: `jira.py comment <KEY> --text "..." --once --allow-write --yes`.
6. **Keep a log** (key, decision, comment yes/no) for the closing summary.
7. **Close.** A table: key, old status, new status, comment. The stories left in Keep with their blocker. If any verdict changed, update the coverage report with its recipe. Do not commit unless asked.

Stories whose AC changed after they were finished belong to [jira-ac-recheck](../jira-ac-recheck/SKILL.md), which writes gap comments and AC rewrites but never moves status.
