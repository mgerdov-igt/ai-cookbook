# Story verdict: judging a Jira story against the code

One set of rules for every skill that decides whether a story is built: `jira-review` (status), `jira-ac-recheck` (AC drift), `jira-size` (close-out sizes) and `jira-to-pr` (close-out). They link here; they do not repeat it.

## Per acceptance criterion

| Verdict | Meaning | Must cite |
|---|---|---|
| **Met** | The behaviour works with the shipped code and config. | A test that proves it (strongest), or a file plus a live check. |
| **Gap** | The AC asks for something the code does not do, or does differently. | The file or test that shows the difference. |
| **Blocked** | It needs another team (host, hardware, platform), another story, or a decision. | The blocking key or the team, and what exactly is missing. |
| **Unclear** | The AC is generic, contradicts how the feature works, or cannot be checked. | The words that are unclear, and the question that would settle them. |

A story with no AC: say so, and judge its description only.

## Evidence rules

- Cite a file, a test or a doc you looked at. Write "not checked" when you did not look. Never claim "built" from a title or a plan.
- A passing test is the strongest evidence. Config alone is weak. A feature with no test is at best Met with a caveat.
- **A simulator is not a live host.** A flow proven only against a simulated host, device or service is not Met for an AC that needs the real one: it is Blocked (name the dependency) or Met for the simulated part only.
- Silent blocking is not "an error message"; a log line is not "shown to the user".
- Run the focused tests that prove the verdict. Tests never wait on the wall clock: time is faked or virtual.

## Done levels

The repo's `.jira-flow.json` names its levels (`levels.ready`, `levels.done`). "Ready" (for example ready for QA) is fair when every AC is Met with evidence. "Done" is one-way in many workflows: only when the owner says so. Partial work keeps its status and gets a comment naming the gap; work waiting on another team stays put with the blocker named.

## Comments

2 to 4 plain sentences: what is built, what the AC asks that is not built, what blocks it (with the key), where the proof is (paths). Blocked on another team: say it in the first sentence. No AI attribution lines, no emoji (Jira Server may reject 4-byte characters). Never comment on another person's issue unless the owner approved that ticket by key.
