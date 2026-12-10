---
name: jira-to-pr
description: Take one Jira story or bug/TIR from requirements to a merged PR. Digest the issue, ask clarifying questions in the session and/or as one Jira comment, write a plan and get it approved, implement it in a separate worktree, open one PR linked both ways with the issue, drive it to merge, then move the issue to its configured status, with a few clean, edited-in-place comments on both sides. Resumable when answers or approval arrive later on Jira. Invoke on "implement VTA-123", "jira-to-pr VTA-123", "work on this ticket", "list my Jira tickets", "take the next Jira ticket", "run with POA-456", "fix TIR ABC-456", "resume VTA-123", "any Jira replies?". Not for many stories at once (use jira-ac-recheck, jira-review or jira-pi-planning).
compatibility: Requires git and GitHub (gh CLI), Python 3.8+ with a Jira Server/DC token, and a background-agent tool.
metadata:
  suite: ai-sdlc
  sdlc-stage: jira
  requires-skills: jira-flow, plan-only, plan-critique, plan-auto-work, pr-describe, github-pr-flow
---

# Jira to PR

One Jira issue (Story or Bug/TIR) → one PR in the current repo → merged. This skill owns the Jira parts (intake, questions and plan comments, status walks, close-out) and calls other skills for the rest: `jira-flow` (`jira.py`, configured by the repo's `.jira-flow.json`), `plan-only` and `plan-critique` (planning method), `plan-auto-work` (build), `pr-describe` (PR body), `github-pr-flow` (preflight, merge readiness, scripts). Full procedure: `PROCEDURE.md` next to this file.

## What to do when invoked

- **Preflight (every invocation, about three commands):**
  1. Find `<jira>` (see PROCEDURE.md, Conventions).
  2. Run `<jira> whoami`. It must print your user and a `config:` path. With no config, stop and point the user to `jira-flow`'s README (Set up a new project).
  3. If the config shown by `whoami` has `"read_only": true` (or `JIRA_FLOW_READ_ONLY=1` is set), tell the user once that Jira will not be changed (comments, links and transitions become dry runs, listed in the final report) and ask whether to continue that way. Only the user flips `"read_only"` in `.jira-flow.json`.
- **`pending` / "any Jira replies?":** run `jira.py pending` and offer to resume the issues it lists.
- **"list my Jira tickets" / "what TIRs do I have?":** run `<jira> mine` with the request's filters (below) and show its output as is: one row per issue (key, type, status, owner, severity or priority, summary) plus a one-line description. Then stop and let the user name the key to run with; start Phase 0 on that key. Do not pick for them.
- **"next ticket" / "next available Jira" / no key given:** pick a candidate with PROCEDURE.md Phase 0 step 0, show the user the top three (key, type, status, severity, summary) with your recommendation, and wait for their choice before any write. Never auto-assign an issue the user did not pick. Turn any qualifiers in the request into `mine` flags: "for Terminal App VTA, Project Iteration 3, a TIR about printing" → `mine --project "Terminal App VTA" --pi "Project Iteration 3" --type TIR --text printing`. Pass the user's words as said; `mine` matches the real names and prints what it chose. If it says a name is ambiguous or matches nothing, ask the user and do not guess.
- **`<KEY>` (new or resume):** do Phases 0 to 2 of `PROCEDURE.md` **inline**, because they need the user: intake, clarifying questions and plan approval. Read only the sections for those phases. If `.jira-flow/<KEY>/state.json` exists, continue from the phase it records.
- **Once the plan is approved:** spawn **one background general-purpose agent** for Phases 3 to 6 and return at once:
  - Copilot CLI: `task` tool, `agent_type: general-purpose`, `mode: background`.
  - Claude Code: `Agent` tool, `subagent_type: general-purpose`, run in background.

  Use this prompt with the placeholders filled in. Do not paste the procedure or the plan into it:

  ```
  Implement Jira issue <KEY> in <REPO_ROOT> and drive it to a merged PR, autonomously.
  Read and follow PROCEDURE.md next to the jira-to-pr skill's SKILL.md
  (give the agent its absolute path: the folder this SKILL.md was loaded from, plus `PROCEDURE.md`),
  starting at Phase 3. State, digest and the approved plan are in <REPO_ROOT>/.jira-flow/<KEY>/.
  ```

  Tell the user in one or two sentences that the run has started, that the result arrives as a background-agent notification, and that their folder and branch are untouched.

- **When the agent reports back:** relay its short report. Only if it lists a stuck walk or read-only dry runs, finish Phase 6b of the procedure inline.

The user can stop at any gate. Answers and approval can come later as Jira replies; the run then ends cleanly and resumes with `jira-to-pr <KEY>`.
