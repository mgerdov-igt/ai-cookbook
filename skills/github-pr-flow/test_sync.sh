#!/usr/bin/env bash
# Self-test for sync.sh: the newer-copy guard, --force, line-end tolerance, the --global closure
# (metadata.requires-skills) and the --shadows report. Builds a throw-away cookbook and HOME; touches
# nothing real.
#
#   bash test_sync.sh          # prints PASS/FAIL per case, exit 1 on any FAIL
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
fails=0; passes=0
ok()  { passes=$((passes+1)); echo "PASS  $1"; }
bad() { fails=$((fails+1)); echo "FAIL  $1"; shift; [ $# -gt 0 ] && printf '      %s\n' "$@"; }

# A small cookbook: github-pr-flow (this sync.sh) requires pr-describe; pr-to-main requires both;
# jira-flow and jira-to-pr are plain; an unrelated skill must NOT be installed by --global.
cb="$root/cookbook/skills"
mkdir -p "$cb/github-pr-flow/scripts" "$cb/pr-to-main" "$cb/pr-describe" "$cb/jira-flow/scripts" "$cb/jira-to-pr" "$cb/unrelated"
cp "$here/sync.sh" "$cb/github-pr-flow/sync.sh"
skill() { # dir requires
  printf -- '---\nname: %s\ndescription: test\nmetadata:\n  suite: ai-sdlc\n%s---\n\nbody\n' "$(basename "$1")" \
    "${2:+  requires-skills: $2
}" > "$1/SKILL.md"
}
skill "$cb/github-pr-flow" "pr-describe"
skill "$cb/pr-to-main" "github-pr-flow, pr-describe"
skill "$cb/pr-describe" ""
skill "$cb/jira-flow" ""
skill "$cb/jira-to-pr" "jira-flow"
skill "$cb/unrelated" ""
printf 'echo one\r\necho two\r\n' > "$cb/github-pr-flow/scripts/pr-x.sh"   # CRLF in the cookbook
printf 'print(1)\n' > "$cb/jira-flow/scripts/jira.py"
printf 'test\n' > "$cb/jira-flow/scripts/test_jira.py"
export HOME="$root/home"; mkdir -p "$HOME"
S="$cb/github-pr-flow/sync.sh"
run() { out=$(bash "$S" "$@" 2>&1); code=$?; }
inst="$HOME/.copilot/skills"

run --apply --global
if [ "$code" = 0 ] && [ -f "$inst/pr-describe/SKILL.md" ] && [ -f "$inst/jira-to-pr/SKILL.md" ] && [ ! -e "$inst/unrelated" ]; then
  ok "--global installs the roots and their requires-skills closure, nothing else"
else bad "--global closure" "exit $code" "$out" "$(ls "$inst")"; fi
if ! grep -q $'\r' "$inst/github-pr-flow/scripts/pr-x.sh"; then ok "copies are written with LF line ends"; else bad "LF copies"; fi

run --check --global
if [ "$code" = 0 ] && grep -q "in sync" <<<"$out"; then ok "CRLF cookbook vs LF copy is not drift"; else bad "CRLF tolerance" "exit $code" "$out"; fi

echo "local edit" >> "$inst/pr-describe/SKILL.md"; touch -d '+1 minute' "$inst/pr-describe/SKILL.md"
run --apply --global
if [ "$code" = 2 ] && grep -q "NEWER" <<<"$out" && grep -q "+local edit" <<<"$out" && grep -q "local edit" "$inst/pr-describe/SKILL.md"; then
  ok "--apply refuses a newer installed copy, prints its diff, leaves it"
else bad "newer-copy guard" "exit $code" "$out"; fi
run --check --global
if [ "$code" = 2 ] && grep -q "NEWER" <<<"$out"; then ok "--check reports the newer copy"; else bad "--check NEWER" "exit $code" "$out"; fi

run --apply --global --force
if [ "$code" = 0 ] && ! grep -q "local edit" "$inst/pr-describe/SKILL.md"; then ok "--apply --force overwrites it"; else bad "--force" "exit $code" "$out"; fi

echo "older drift" >> "$inst/jira-flow/SKILL.md"; touch -d '-1 day' "$inst/jira-flow/SKILL.md"
run --apply --global
if [ "$code" = 0 ] && ! grep -q "older drift" "$inst/jira-flow/SKILL.md"; then ok "an older copy is updated without --force"; else bad "older copy" "exit $code" "$out"; fi

repo="$root/repo"; mkdir -p "$repo/tools/jira"
run --apply --repo "$repo"
if [ -f "$repo/tools/pr-review/pr-x.sh" ] && [ -f "$repo/tools/jira/jira.py" ] && [ ! -e "$repo/tools/jira/test_jira.py" ]; then
  ok "--repo copies the scripts, not the tests"; else bad "--repo" "$out"; fi

mkdir -p "$repo/.claude/skills"; cp -r "$cb/jira-to-pr" "$repo/.claude/skills/"
cp -r "$cb/unrelated" "$HOME/.copilot/skills/"; echo "mine" >> "$HOME/.copilot/skills/unrelated/SKILL.md"
run --shadows --repo "$repo"
if grep -q "IDENTICAL $repo/.claude/skills/jira-to-pr" <<<"$out" && grep -q "OVERRIDE  $HOME/.copilot/skills/unrelated" <<<"$out" \
   && grep -q "IDENTICAL $HOME/.copilot/skills/pr-describe" <<<"$out"; then
  ok "--shadows reports IDENTICAL and OVERRIDE copies, personal and project"
else bad "--shadows" "$out"; fi

skill "$cb/pr-describe" "missing-skill"
run --check --global
if [ "$code" != 0 ] && grep -q "MISSING  skill 'missing-skill'" <<<"$out"; then ok "a required skill that does not exist fails the check"; else bad "missing dependency" "exit $code" "$out"; fi

echo "-- $passes passed, $fails failed"
[ "$fails" -eq 0 ]
