# Managing Long AI Chats

Use these steps to keep long tasks clear, and cheap.

## Why long chats cost more

An AI coding agent sends the whole chat to the model again on every turn:
instructions, files it read, tool output, earlier replies. The provider caches
it, so each turn pays a cheap read of everything so far. The cache lasts only a
few minutes. After a pause, the next turn writes the whole chat again, at a
higher price.

So the cost of a turn grows with the size of the chat. Measured on about
24,000 Claude Code turns (December 2026):

- About 90% of the cost was the chat being re-read or re-written. The model's
  own replies were about 10%.
- 70% of the cost came from turns where the chat was already over 500K tokens.
- 2-3% of turns, the ones right after a pause in a big chat, were a third of
  the cost.
- A fresh chat starts at about 30K tokens.

## Continue or start over

Resume when:
- The goal is unchanged
- The previous session ended mid-task
- The existing context is still accurate and not very large

Start fresh when:
- The objective changed
- You reached a milestone (a merged PR, a release, a finished plan step)
- The last session became noisy or confused
- The chat is very large and you have been away for more than a few minutes

## Keep the context small

- Do one task per chat.
- Use the compact command when the topic changes (Claude Code: `/compact`).
- Ask for filtered output (`grep`, `head`, error lines), not whole logs or files.
  Everything a tool returns stays in the chat for every later turn.
- Give big reading jobs to a subagent with a short, self-contained brief, and
  ask for a short report back.
- Run long builds and test suites in the background, not while a big chat waits.

## Save a short update before you start over

Put the state where the next chat can find it: the plan's status line, a notes
or memory file, and committed work. Then pass it on with this format:

```text
Goal: <current objective>
Status: <done / in progress / blocked>
Files: <key files touched>
Verified: <tests or checks completed>
Next: <single next step>
```

## Choose the model by cost per finished task

A cheaper model that needs more turns pays for the chat again on each turn. In
the same measurement, Claude Sonnet (half the Opus price per token) needed
about 20% more turns and still cost 0.5-0.8x of Opus per unit of work. Use the
cheaper model for subagents and routine work. Keep the stronger model for hard
work where it saves rework.

## Keep work separate

- Use one branch for each related change.
- Keep a large refactor separate from a small fix.
- Save or commit your changes before starting a new AI chat.
- Use `git worktree` (a second working copy) for parallel experiments.

## Simple rule

If the summary is harder to read than the code changes, the chat ran too long.

## Related docs

- [Common best practices](./COMMON-BEST-PRACTICES.md)
- [Failure recovery](./FAILURE-RECOVERY.md)
- [Copilot CLI commands](../tools/copilot-cli/COMMANDS.md)
- [Claude Code commands](../tools/claude-code/COMMANDS.md)
