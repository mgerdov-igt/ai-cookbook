---
name: plan-critique
description: "Attack a finished plan before you approve it: act as a senior software architect, find the 5 most serious gaps (edge cases, errors and recovery, concurrency, security, done criteria nobody can check), give a fix for each, and update the plan. Use for \"critique this plan\", \"try to break this plan\", \"plan critique\", \"/plan-critique\", or when plan-only offers it before approval. Changes only the plan. Not for code review (use pre-push)."
metadata:
  suite: ai-sdlc
  sdlc-stage: plan
---

# Plan critique

Find what is wrong with a finished plan before a person approves it. Change only the plan.

## When to use

- A plan is finished (decisions, done criteria, steps) and is not approved yet.
- [plan-only](../plan-only/SKILL.md) offers this step before approval.
- Someone asks "critique this plan" or "try to break this plan".

## When not to use

- The plan is still being written: finish the questions first.
- You want a review of code or a diff: use [pre-push](../pre-push/SKILL.md).

## Steps

1. Read the whole plan document. If you cannot find it, ask for the path once.
2. Act as a senior software architect who wants this plan to fail. Look for gaps in these areas:
   - edge cases;
   - errors and recovery;
   - concurrency;
   - security;
   - done criteria that nobody can check.
3. List the 5 most serious gaps, worst first. For each gap, give: the area, what can go wrong, and the fix.
4. Do not invent requirements. If a fix needs a product decision, do not choose it: ask the person, with your recommended answer.
5. Update the plan with the fixes that need no product decision. Record each one under a dated "Critique" heading in the plan.
6. End with: what changed in the plan, the open product questions, and "ready to approve" or "not ready, because ...".

## Gotchas

- **Never** pad the list to reach 5. If you find fewer real gaps, say so.
- **Never** change code, config, or tests. The only file you may edit is the plan document.
- **Never** start the work after the critique. A person approves the plan and says when to start.
- A done criterion is checkable only if it names its check: a test, a command, or a thing a person can see.

## Verification

The reply lists at most 5 gaps, each with an area and a fix, and the plan document has a new dated "Critique" heading.
