#!/usr/bin/env bash
# Preflight before any push or PR write: is this repo on a host these scripts support, and is
# gh signed in there? Callers (pr-to-main, jira-to-pr, pr-split) run it before the first push,
# so a wrong host fails at once instead of after a push.
#
#   pr-preflight.sh
#
# Reads `.ai-sdlc.json` at the repo root when present: "vcsHost" (default "github"). The GitHub
# host is $GH_HOST (GitHub Enterprise) or github.com. The remote is $PR_REMOTE or origin.
#
# Exit codes:
#   0   ready: the remote is on the expected GitHub host and gh is signed in there
#   30  HOST: the repo declares another vcsHost, or the remote is on another host. Stop before any push.
#   31  AUTH: gh is not signed in to that host
#   1   not a git repo, no such remote, or an unreadable .ai-sdlc.json
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=_common.sh
source "$here/_common.sh"

remote="${PR_REMOTE:-origin}"
top=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "PREFLIGHT: not inside a git repo" >&2; exit 1; }
url=$(git -C "$top" remote get-url "$remote" 2>/dev/null) || { echo "PREFLIGHT: no '$remote' remote" >&2; exit 1; }

host=$(python3 - "$url" <<'PY'
import re, sys
u = sys.argv[1]
m = re.match(r'^[a-z][a-z0-9+.-]*://(?:[^@/]+@)?([^/:]+)', u) or re.match(r'^(?:[^@/]+@)?([^:/]+):', u)
print(m.group(1).lower() if m else "")
PY
)

declared=github
if [ -f "$top/.ai-sdlc.json" ]; then
  declared=$(python3 - "$top/.ai-sdlc.json" <<'PY'
import json, sys
try:
    v = json.load(open(sys.argv[1], encoding="utf-8")).get("vcsHost") or "github"
except (OSError, ValueError, AttributeError) as e:
    sys.stderr.write("PREFLIGHT: cannot read .ai-sdlc.json: %s\n" % e)
    sys.exit(1)
print(str(v).strip().lower())
PY
) || exit 1
fi

expected="${GH_HOST:-github.com}"
expected="${expected,,}"
if [ "$declared" != "github" ]; then
  echo "PREFLIGHT host: .ai-sdlc.json says vcsHost=$declared; these PR scripts support GitHub only. Stop before any push."
  exit 30
fi
if [ "$host" != "$expected" ]; then
  echo "PREFLIGHT host: remote '$remote' is on '${host:-?}', expected '$expected' (GitHub; set GH_HOST for GitHub Enterprise). Stop before any push."
  exit 30
fi
if ! gh auth status --hostname "$expected" >/dev/null 2>&1; then
  echo "PREFLIGHT auth: gh is not signed in to $expected (run: gh auth login --hostname $expected)."
  exit 31
fi
echo "PREFLIGHT ok: '$remote' is on $expected and gh is signed in."
