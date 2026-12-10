#!/usr/bin/env bash
# Keep every copy of the cookbook's skills and tooling identical to the cookbook (the only place a
# skill is edited).
#
#   sync.sh --check  [--repo <path>]... [--global]   report drift, change nothing (exit 1 if any)
#   sync.sh --apply  [--repo <path>]... [--global] [--force]
#                                                    copy the cookbook files over the copies
#   sync.sh --shadows [--repo <path>]...             list every copy of a cookbook skill outside the
#                                                    cookbook: IDENTICAL (remove it) or OVERRIDE (kept on
#                                                    purpose, review it). Changes nothing.
#
#   --repo <path>   a repo that carries the scripts: <path>/tools/pr-review/*.sh, and, when the
#                   repo has tools/jira/ or .jira-flow.json, <path>/tools/jira/*.py from jira-flow.
#                   With --shadows: also the repo's .claude/skills, .github/skills, .agents/skills.
#   --global        the personal skill folders ~/.claude/skills and ~/.copilot/skills get
#                   github-pr-flow, pr-to-main, jira-flow, jira-to-pr and every skill they list in
#                   `metadata.requires-skills` (the closure). For machines WITHOUT TauShell: with
#                   TauShell, a personal copy shadows the one TauShell serves.
#   --force         --apply overwrites a copy that is newer than the cookbook file.
#
# Guard: --apply refuses to overwrite a copy that differs from the cookbook AND is newer than it
# (someone edited the installed copy). It prints the diff to port back first and exits 2.
# Line-end differences (CRLF vs LF) are not drift; copies are written with LF line ends.
# Repo-specific files (README.md, playbooks, .jira-flow.json, .ai-sdlc.json, backlog) are never touched.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILLS="$(cd "$HERE/.." && pwd)"
GLOBAL_ROOTS=(github-pr-flow pr-to-main jira-flow jira-to-pr)

mode=""; repos=(); global=0; force=0
while [ $# -gt 0 ]; do
  case "$1" in
    --check|--apply|--shadows) mode="$1" ;;
    --repo) shift; repos+=("${1:?--repo needs a path}") ;;
    --global) global=1 ;;
    --force) force=1 ;;
    *) echo "unknown argument: $1" >&2; exit 1 ;;
  esac
  shift
done
[ -n "$mode" ] || { sed -n '2,25p' "$0" | sed 's/^# \{0,1\}//'; exit 1; }

drift=0; refused=0
same() { # a b: equal content, ignoring CR
  cmp -s <(tr -d '\r' < "$1") <(tr -d '\r' < "$2")
}
sync_file() { # src dst
  if [ -f "$2" ] && same "$1" "$2"; then return 0; fi
  drift=1
  if [ -f "$2" ] && [ "$2" -nt "$1" ] && [ "$force" -eq 0 ]; then
    refused=1
    echo "NEWER    $2  (edited after the cookbook copy; port its changes back, or --force)"
    diff -u <(tr -d '\r' < "$1") <(tr -d '\r' < "$2") | sed -n '3,80p' | sed 's/^/         /'
    return 0
  fi
  if [ "$mode" = "--apply" ]; then
    mkdir -p "$(dirname "$2")" && tr -d '\r' < "$1" > "$2" && echo "updated  $2"
  else
    echo "DRIFT    $2"
  fi
}
sync_tree() { # srcdir dstdir
  local f rel
  while IFS= read -r f; do
    rel="${f#"$1"/}"
    sync_file "$f" "$2/$rel"
  done < <(find "$1" -type f -not -path "*/__pycache__/*")
}
requires() { # skill -> the skills its SKILL.md lists in metadata.requires-skills, one per line
  local md="$SKILLS/$1/SKILL.md"
  [ -f "$md" ] || return 0
  sed -n '/^---/,/^---/p' "$md" | tr -d '\r' | sed -n 's/^[[:space:]]*requires-skills:[[:space:]]*//p' \
    | tr ',' '\n' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//' | grep -v '^$' || true
}
closure() { # roots... -> the roots plus everything they require, transitively, once each
  local -a todo=("$@") done=(); local s r seen
  while [ "${#todo[@]}" -gt 0 ]; do
    s="${todo[0]}"; todo=("${todo[@]:1}")
    seen=0; for r in "${done[@]}"; do [ "$r" = "$s" ] && seen=1; done
    [ "$seen" -eq 1 ] && continue
    if [ ! -d "$SKILLS/$s" ]; then echo "MISSING  skill '$s' is required but not in $SKILLS" >&2; drift=1; continue; fi
    done+=("$s")
    while IFS= read -r r; do [ -n "$r" ] && todo+=("$r"); done < <(requires "$s")
  done
  printf '%s\n' "${done[@]}"
}

if [ "$mode" = "--shadows" ]; then
  roots=("$HOME/.copilot/skills" "$HOME/.claude/skills" "$HOME/.agents/skills")
  for r in "${repos[@]}"; do roots+=("$r/.claude/skills" "$r/.github/skills" "$r/.agents/skills"); done
  found=0
  for d in "$SKILLS"/*/; do
    s="$(basename "$d")"; [ -f "$d/SKILL.md" ] || continue
    for root in "${roots[@]}"; do
      [ -d "$root/$s" ] || continue
      found=1; diffs=0
      while IFS= read -r f; do
        rel="${f#"$d"}"; [ -f "$root/$s/$rel" ] && same "$f" "$root/$s/$rel" || diffs=$((diffs+1))
      done < <(find "$d" -type f -not -path "*/__pycache__/*")
      extra=$(cd "$root/$s" && find . -type f -not -path "*/__pycache__/*" | while IFS= read -r f; do [ -f "$d/${f#./}" ] || echo x; done | wc -l)
      if [ "$diffs" -eq 0 ] && [ "$extra" -eq 0 ]; then echo "IDENTICAL $root/$s"
      else echo "OVERRIDE  $root/$s  ($diffs file(s) differ or missing, $extra extra)"; fi
    done
  done
  [ "$found" -eq 0 ] && echo "no shadow copies"
  exit 0
fi

for r in "${repos[@]}"; do
  [ -d "$r" ] || { echo "no such repo: $r" >&2; exit 1; }
  for f in "$HERE"/scripts/*.sh; do sync_file "$f" "$r/tools/pr-review/$(basename "$f")"; done
  if [ -d "$r/tools/jira" ] || [ -f "$r/.jira-flow.json" ]; then
    for f in "$SKILLS"/jira-flow/scripts/*.py; do
      case "$f" in */test_*) continue ;; esac
      sync_file "$f" "$r/tools/jira/$(basename "$f")"
    done
  fi
done

if [ "$global" -eq 1 ]; then
  mapfile -t install < <(closure "${GLOBAL_ROOTS[@]}")
  for root in "$HOME/.claude/skills" "$HOME/.copilot/skills"; do
    for sk in "${install[@]}"; do sync_tree "$SKILLS/$sk" "$root/$sk"; done
  done
fi

[ "$drift" -eq 0 ] && echo "in sync"
[ "$refused" -eq 1 ] && { echo "refused: copies newer than the cookbook (see NEWER above)"; exit 2; }
[ "$mode" = "--check" ] && exit "$drift"
exit 0
