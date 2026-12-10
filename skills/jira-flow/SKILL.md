---
name: jira-flow
description: Read and update Jira Server/Data Center issues with the jira.py CLI. Look up any issue by its key (for example VTA-123) - fields, acceptance criteria, comments, attachments, change history - and comment, move it along the workflow, set fields, fix versions and sprints, with a dry run before every write. Use whenever the user names a Jira issue key or asks to read, comment on or update a Jira issue - "what does VTA-500 say", "read this Jira", "comment on VTA-77", "move it to In Development", "which stories had their AC changed", "what did we change in Jira". Not for whole workflows - one issue to a merged PR (jira-to-pr), status review (jira-review), AC drift (jira-ac-recheck), estimating story points or "how big is" a story (jira-size), PI planning (jira-pi-planning).
compatibility: Requires Python 3.8+ and a Jira Server/DC personal access token; the repo's .jira-flow.json.
metadata:
  suite: ai-sdlc
  sdlc-stage: jira
---

# jira-flow

One script, `jira.py` (Python 3.8+, standard library only), plus `jira_text.py` (pure helpers). Everything project-specific lives in the repo's `.jira-flow.json`. Judging a story against the code (for every Jira skill): [STORY-VERDICT](references/STORY-VERDICT.md).

**Script location:** `<repo>/tools/jira/jira.py` if the repo carries a synced copy, else `scripts/jira.py` next to this SKILL.md (the folder this skill was loaded from). Run it from the repo root, so it finds `.jira-flow.json` and the token file. `python3 jira.py` with no arguments prints the full usage.

## Rules

1. **Writes are dry runs.** Run every write once without `--yes`, read the `PLAN` lines, then repeat with `--yes` only if the user asked for that change. `"read_only": true` blocks writes unless the invocation includes `--allow-write`; writes still need `--yes`. `JIRA_FLOW_READ_ONLY=1` is a hard lock that cannot be overridden.
2. **Ownership.** Writes skip issues assigned to someone else (`SKIP`). Use `--force-owner` only when the user says so.
3. **Never statuses.** A profile's `never` list (wildcards allowed, for example `Closed*`) is refused by `walk` and by `transition` unless `--allow-never` is given with the user's explicit OK. For a terminal status after the normal path, `walk KEY --to "Done" --allow-never` follows the configured path and then attempts that one final live transition; it does not unban other statuses or transition names.
4. **Token.** From `JIRA_TOKEN`, or the gitignored notes file named in the config (`ai-jira-token: <value>`). Never print it, never paste it into a command line or a comment.
5. **Text is wiki markup.** Jira Server renders wiki markup, not Markdown. `comment --md`, `upsert-comment` and `md2wiki` convert. Avoid emoji: Jira Server on MySQL utf8 may reject 4-byte characters.
6. **Batches go through `apply`.** More than one or two edits: build a plan with `draft-plan`, show the `apply` dry run, apply after the user's OK. Do not write inline Python against `jira.py`; if a script is unavoidable, use `jira.open_tool()`, never patch module globals.

## Token-saving habits

- Start with `digest KEY`: it writes `.jira-flow/KEY/digest.md` once (fields by profile, links, comments, attachments). Read that file; do not call `show --full`, `comments` and `transitions` separately.
- Logs are never read whole. `digest` writes `<log>.reduced.txt`: line count, time span, level counts, first/last lines, every distinct error/warning block with context and stack-trace tail, deduplicated with repeat counts. If the issue gives a time window ("between 00:10 and 00:20"), pass `--window 00:10-00:20`. Grep the full file only for something specific.
- xlsx → csv preview, zip → listing with reduced text members, pdf → text (with `pdftotext`), video → frames (with `ffmpeg`), images: view them.
- Re-running `digest` marks only new comments and attachments as `NEW`, so a resumed run reads the delta.
- `brief`, `mine`, `pi` and `search` print one line per issue.

If attachment downloads come back as a login page (SSO or 2FA plugins block token downloads), `digest` says `NOT DOWNLOADED` and names the file. Ask the user to save it into `.jira-flow/KEY/attachments/` from the browser and re-run `digest`; it picks the file up by name and size.

## Common commands

| Need | Command |
|---|---|
| Who am I, which config | `whoami` |
| Everything about one issue, cached | `digest KEY [--window HH:MM-HH:MM]` |
| My open work | `mine [--project P] [--pi V] [--type T] [--status S] [--text W] [--jql J] [--max N]`: loose names allowed ("Terminal App", "PI 3"); it prints what they matched |
| Move forward along the workflow | `walk KEY --event started\|plan_approved\|fixed\|pr_opened\|merged` or `--to "<status>"` or `--level ready` or `--level done` (config `levels`; `done` is one-way and still needs `--allow-never`); screen fields from `--fields-file f.json` |
| Move issues between sprints | `sprint KEY... --to "<sprint name>"\|<id>\|backlog [--board ID]` (dry run unless `--yes`) |
| Set, add or remove a fix version (PI) | `fixversion KEY... --set\|--add\|--remove "PI 4"` (loose names echoed; an issue whose edit screen lacks the field is named and skipped) |
| Field changes in a window (custom fields too) | `history --jql J --field "Acceptance Criteria" --since 2d [--until T] [--substantive] [--full]` |
| What I changed, for managers | `history --jql J --by me --comments --md --since <date>` |
| A reviewed batch of edits, comments, sprints | `draft-plan KEY... --field F --out plan.json`, edit the `to` values, then `apply plan.json` (dry run), then `apply plan.json --yes` |
| A plain comment, never twice | `comment KEY --text "..." --once` |
| Explicitly authorized terminal exception | `walk KEY --to "Done" --allow-never [--allow-write] [--yes]` |
| See what a transition requires | `transitions KEY --fields` (`*` = required) |
| One edited-in-place bot comment | `upsert-comment KEY --marker questions\|plan\|status --title T --file f.md` |
| Human answers to it | `replies KEY --marker questions` (prints `APPROVED` for a plan approval) |
| My issues with new answers | `pending` |
| Link a PR | `remotelink KEY --url <PR url> --title "PR #n" [--resolved]` |
| New project setup | `init --project P --sample KEY --out .jira-flow.json` |

`walk` moves one step at a time toward the target along the profile's `path`, never backward or past the target. It never enters a `never` status unless `--allow-never` explicitly authorizes that target. It stops and names any required screen field missing from `--fields-file` (keys are field names or ids). Run `walk` once without `--yes` to preview the first live step and validate required fields for the route. It is a no-op when the issue is already at or past the target.

Configuration schema and setup: [README.md](README.md). End-to-end issue-to-merged-PR automation: the `jira-to-pr` skill.
