---
name: docs-governance
description: Audit and reconcile a repository's documentation with evidence and approval gates - assess or plan a docs layout (docs-00), audit for stale, duplicate, missing or conflicting knowledge with DOC-* findings and freshness scores (docs-01), and apply approved findings without losing unique knowledge (docs-02). Use for "audit our docs", "clean up stale documentation", "which docs should we merge or archive", "plan a docs layout", "apply DOC-003". Not for a quick check that docs match the code (use docs-sync-audit) or for architecture and refactors (use repository-governance).
metadata:
  suite: ai-sdlc
  sdlc-stage: govern
  requires-skills: repository-governance, docs-sync-audit
---

# Docs Governance

Keep documentation small, current and trustworthy. Each change is backed by evidence, approved before it happens, and never loses unique knowledge. Architecture work is the sibling skill [repository-governance](../repository-governance/SKILL.md); both use its [governance contract](../repository-governance/references/GOVERNANCE-CONTRACT.md) (scope rules, trust labels, confidence, the finding format, freshness scoring, documentation debt, AI context).

## Pick a workflow

Workflow names carry their run order: `docs-00` -> `docs-01` -> `docs-02`. A step can start alone when its input exists (for example, approved findings from an earlier audit).

| Step | Request | Workflow | Writes? |
|---|---|---|---|
| docs-00 | Assess or plan a documentation layout | [docs-00 structure](references/DOCS-00-STRUCTURE.md) | No, unless a migration is approved |
| docs-01 | Audit docs for stale, duplicate, missing, or conflicting knowledge | [docs-01 audit](references/DOCS-01-AUDIT.md) | No |
| docs-02 | Apply approved `DOC-*` findings | [docs-02 reconcile](references/DOCS-02-RECONCILE.md) | Docs, within approval |

Flow: docs-00 structure (optional reference) -> docs-01 audit -> user approves `DOC-*` IDs -> docs-02 reconcile.

docs-01 does not re-implement the drift check: for "does this doc still match the code, commands, config and links", run [docs-sync-audit](../docs-sync-audit/SKILL.md) on the docs in scope and turn its findings into `DOC-*` findings. If a skill listed in `requires-skills` is missing next to this one, stop and name it.

If the user gives no scope, propose one and start with the read-only audit (docs-01).

## Rules that always apply

- Read the repository's own instructions first. They win over this skill.
- Audits are read-only and return a report. An audit request never authorizes fixes.
- Execute only approved finding IDs. Re-check each one against the current tree first.
- Before removing any document or section, ask: what unique knowledge disappears? Merge or convert it first.
- Never open excluded or private notes. Never copy secrets into reports or context files.
- Use the repository's own checks. Report checks that failed or did not run. Do not commit or push unless asked.

## Output

- Audits: one report with scope, coverage limits, `DOC-*` findings, and a prioritized plan.
- Execution: APPLIED, SKIPPED, BLOCKED, or SUPERSEDED per finding, with changed files, checks run, and remaining risks.
