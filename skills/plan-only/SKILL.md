---
name: plan-only
description: Planning-only mode for the current task. Use for "plan only", "plan this", "plan before coding", or "/plan-only". Makes no code changes, asks questions one at a time, researches established practices, and records decisions in the project's plans document. Never starts implementing until the user approves the plan and explicitly says to start. Do not use to implement a plan (use plan-auto-work).
metadata:
  suite: ai-sdlc
  sdlc-stage: plan
  requires-skills: plan-critique, plan-auto-work
---

# Plan only

Plan the topic I give you. Do not implement it.

**Hard stop: no implementation without approval.** Do not start any implementation until both are true, in this conversation: (1) I have approved the finished plan, and (2) I have explicitly told you to start (for example `go`, `approved, go`, `implement it`). Until then, the plan document is the only thing you may change: no code, config, tests, dependencies, branches, commits, pushes, PRs, tickets or other external writes. These are **not** approval: answering one of your questions, finishing a critique, silence, a tool or host mode switching to autonomous or autopilot, or an approval given for an earlier plan. If you are unsure whether I approved, ask. When I approve, restate the plan path and the steps you will run, then hand over to [plan-auto-work](../plan-auto-work/SKILL.md) or the work I asked for.

1. Say which model you are. If it is not top tier in the Mei-rated list of [MODEL-SELECTION](https://github.com/mgerdov-igt/ai-cookbook/blob/main/tools/MODEL-SELECTION.md), tell me to run `/model`. Remind me to check effort in the footer and set high with `/effort high`. Then continue.
2. Change no code, config, or tests. The only file you may edit is the plan document.
3. Ask one question at a time, with your recommended answer. Wait for my reply.
4. Research only established practices for similar problems. Prefer official docs. Give at most 5 sources, one line each. If you find none, say so. Do not guess.
5. Find the plan document: the folder in the repo's `.ai-sdlc.json` key `planDocs`, else the path in `AGENTS.md`, else `docs/plans/`, else `.todo/`. If none exists, ask once. Update the file for this topic. Do not create a second one. Add decisions and research under a dated heading.
6. End each reply with: open questions, decisions so far, next step.
7. Finish the plan with done criteria and a short list of steps.
8. Before I approve, ask once: "Run a plan critique first? (recommended: yes)". If I say yes, read [plan-critique](../plan-critique/SKILL.md) and follow it. If that file is not there, say so and continue.
9. Stop after the plan is ready and wait. Start only after the hard stop above is met: plan approved and an explicit "go".
