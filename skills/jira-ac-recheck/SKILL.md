---
name: jira-ac-recheck
description: Recheck finished Jira stories after their acceptance criteria (AC) changed. Find stories in given fix versions whose AC changed in a window (Jira changelog), judge each new AC against the code, config, tests and docs, show a summary first, then, after one batch approval, post gap comments and AC rewrites through a reviewed apply plan, and finish with a table for managers and BAs. Never moves status. Use for "the AC were updated, are our Done stories still done", "recheck Done stories against the new AC", "which finished Jiras have new gaps", "ac recheck". Not for status decisions on partly built stories (use jira-review).
compatibility: Requires Python 3.8+ and a Jira Server/DC token (jira-flow).
metadata:
  suite: ai-sdlc
  sdlc-stage: jira
  requires-skills: jira-flow
---

# Jira AC recheck

The owner approves every Jira write. You gather evidence, show a summary, build a plan, and apply it only after an explicit OK.
Tool: `jira.py` from [jira-flow](../jira-flow/SKILL.md) (the repo's `tools/jira/jira.py` if present), run from the repo root. Verdict, evidence and comment rules: [STORY-VERDICT](../jira-flow/references/STORY-VERDICT.md).

## Rules that never bend

- **Never move status.** This skill writes AC and comments only. Status moves belong to [jira-review](../jira-review/SKILL.md).
- **Writes go through `apply`.** No inline Python against `jira.py`, no one-off `set` loops. A config `read_only` lock means the write is `apply plan.json --allow-write --yes`, after a dry run the owner has seen. `JIRA_FLOW_READ_ONLY=1` is a hard lock: stop and say so.
- **Other people's stories.** Read and judge them, but write to one only when the owner approves that ticket by key: `"forceOwner": true` on that entry, never on a ticket the owner did not name.

## Steps

1. **Inputs.** Fix versions (use the Jira names; `jira.py mine --pi "PI 4"` shows what a loose name matches), the window (default the last 2 days), statuses (default the done levels from `.jira-flow.json` `levels`). Say them back in one line.
2. **Find the stories.**
   ```bash
   jira.py history --jql 'project = <P> AND fixVersion in ("<v1>", "<v2>") AND status in ("<done>", "<ready>")' \
     --field "Acceptance Criteria" --substantive --since <start> --until <end>
   ```
   Placeholder-only edits (config `placeholders`) are hidden. Check any `INCOMPLETE changelog` issue by hand. Name the stories whose AC was only cleared ("Added then cleared", "Cleared"): nothing to recheck.
3. **Read each story.** `jira.py show <KEY>` and its linked dependency stories.
4. **Judge each AC** with STORY-VERDICT (Met / Gap / Blocked / Unclear, each with its evidence), running the focused tests that prove it.
5. **Summary first, no writes.** One table per status: key, title, owner, proposed action (`gap comment`, `AC rewrite`, `blocker comment`, `nothing`), one line why. Then the stories with no gap, and what you could not prove (hardware, live host). Ask the owner to decide the whole list in one answer. Their words win over your proposals.
6. **Build the plan** from a fresh read, then edit it:
   ```bash
   jira.py draft-plan <KEY1> <KEY2> --field "Acceptance Criteria" --out .jira-flow/ac-recheck-plan.json
   ```
   Set each `to` to the approved AC text; keep `from` as drafted (it guards against an edit made in the meantime). Drop the `set` entry for a story that only gets a comment. Add `"comment"` with the approved text. Add `"forceOwner": true` only on tickets the owner named.
7. **Dry run, then apply.**
   ```bash
   jira.py apply .jira-flow/ac-recheck-plan.json
   jira.py apply .jira-flow/ac-recheck-plan.json --allow-write --yes
   ```
   Show the dry run (other people's issues are listed in their own block) and wait for the OK. Exit 3: read the `SKIP` lines (a changed field, status or owner) and ask before rebuilding the plan. Exit 1: run the same plan again; done fields and posted comments are skipped.
8. **Close with the table for managers and BAs.**
   ```bash
   jira.py history --jql 'project = <P>' --by me --comments --md --since <apply start> --until <now>
   ```
   Under it, say in plain words where gap comments were added and where the AC were rewritten. Do not commit unless asked.

## Writing the AC

Given / When / Then, one behaviour per block, matching what the owner decided (for example "match the hardware's levels", "the quiet condition wins over every timeout"). Describe current behaviour only when the owner asked to align the AC with it. Jira renders wiki markup; plain text with blank lines between blocks is safe.
