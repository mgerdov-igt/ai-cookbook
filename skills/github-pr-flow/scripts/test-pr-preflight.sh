#!/usr/bin/env bash
# Self-test for pr-preflight.sh. Builds throw-away repos with different remotes and a
# `.ai-sdlc.json`, and replaces `gh` with a stub on PATH (GH_STUB_AUTH=ok|fail).
#
#   bash test-pr-preflight.sh          # prints PASS/FAIL per case, exit 1 on any FAIL
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPT="$here/pr-preflight.sh"
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
fails=0; passes=0
ok()  { passes=$((passes+1)); echo "PASS  $1"; }
bad() { fails=$((fails+1)); echo "FAIL  $1"; shift; [ $# -gt 0 ] && printf '      %s\n' "$@"; }

mkdir -p "$root/bin"
cat > "$root/bin/gh" <<'EOF'
#!/usr/bin/env bash
case "$*" in
  "auth status --hostname "*) [ "${GH_STUB_AUTH:-ok}" = ok ] ;;
  *) echo "gh stub: unexpected $*" >&2; exit 1 ;;
esac
EOF
chmod +x "$root/bin/gh"
export PATH="$root/bin:$PATH"
unset GH_HOST PR_REMOTE

repo() { # name url [ai-sdlc json] -> cd into it
  local d="$root/$1"; mkdir -p "$d"; cd "$d" || exit 1
  git init -q; git remote add origin "$2"
  if [ -n "${3:-}" ]; then printf '%s\n' "$3" > .ai-sdlc.json; fi
}
expect() { # label code
  local out code; out=$(bash "$SCRIPT" 2>&1); code=$?
  if [ "$code" = "$2" ]; then ok "$1 (exit $code)"; else bad "$1" "want exit $2, got $code" "$out"; fi
}

repo https 'https://github.com/o/r.git';           GH_STUB_AUTH=ok   expect "github.com over https, signed in" 0
repo ssh   'git@github.com:o/r.git';               GH_STUB_AUTH=ok   expect "github.com over ssh, signed in" 0
repo auth  'https://github.com/o/r.git';           GH_STUB_AUTH=fail expect "github.com, gh not signed in" 31
repo gitlab 'https://gitlab.com/o/r.git';          GH_STUB_AUTH=ok   expect "remote on gitlab.com" 30
repo decl  'https://github.com/o/r.git' '{"vcsHost": "gitlab"}'; GH_STUB_AUTH=ok expect "repo declares vcsHost gitlab" 30
repo ghe   'https://ghe.example.com/o/r.git';      GH_HOST=ghe.example.com GH_STUB_AUTH=ok expect "GitHub Enterprise via GH_HOST" 0
repo ghe2  'https://ghe.example.com/o/r.git';      GH_STUB_AUTH=ok   expect "enterprise remote without GH_HOST" 30
repo bad   'https://github.com/o/r.git' '{not json'; GH_STUB_AUTH=ok expect "unreadable .ai-sdlc.json" 1
repo norem 'https://github.com/o/r.git'; git remote remove origin;  expect "no origin remote" 1

echo "-- $passes passed, $fails failed"
[ "$fails" -eq 0 ]
