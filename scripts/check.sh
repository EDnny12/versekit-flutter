#!/usr/bin/env bash
# Explicit local gates. Compatible with macOS Bash 3.2; no installs or deploys.
set -euo pipefail

usage() {
  cat <<'HELP'
Usage: ./scripts/check.sh [--base REF] docs|flutter|functions|rules|hosting|all [...]

  docs       Git whitespace check and this script's Bash syntax only.
  flutter    Check changed/new Dart formatting, analyze and run Flutter tests.
  functions  Run existing Functions lint and tests (tests also build TypeScript).
  rules      Run existing Firestore/Storage emulator rules/integration tests.
  hosting    Run test/hosting/*.mjs with Node's test runner.
  all        Run all of the above (not codegen, native builds or manual QA).
  --base REF Compare tracked changes to this commit/ref (default: HEAD).

Profiles can be combined. Flutter formatting also checks untracked Dart files.
Nothing is installed, auto-formatted or deployed. Missing prerequisites fail.
See docs/engineering/workflow.md for scope, codegen, review and human approval.
HELP
}

fail() { printf 'check: %s\n' "$*" >&2; exit 2; }
require_command() { command -v "$1" >/dev/null 2>&1 || fail "Missing tool: $1"; }
run() { printf '\n>'; printf ' %q' "$@"; printf '\n'; "$@"; }

check_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$check_root"
check_base=HEAD
check_selected=0
check_flutter=0
check_functions=0
check_rules=0
check_hosting=0

while [ "$#" -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --base)
      [ "$#" -ge 2 ] || fail '--base requires a commit/ref.'
      check_base="$2"
      shift 2
      continue
      ;;
    docs) ;;
    flutter) check_flutter=1 ;;
    functions) check_functions=1 ;;
    rules) check_rules=1 ;;
    hosting) check_hosting=1 ;;
    all) check_flutter=1; check_functions=1; check_rules=1; check_hosting=1 ;;
    *) fail "Unknown profile/option: $1 (use --help)" ;;
  esac
  check_selected=1
  shift
done
[ "$check_selected" -eq 1 ] || { usage >&2; exit 2; }

# Check prerequisites for every selected profile before starting any suite.
require_command git
# Avoid depending on a host fsmonitor daemon from a sandboxed agent session.
check_base="$(git -c core.fsmonitor=false rev-parse --verify --end-of-options "${check_base}^{commit}")" ||
  fail 'Base must resolve to an existing commit.'
if [ "$check_flutter" -eq 1 ]; then
  require_command dart
  require_command flutter
  [ -f .dart_tool/package_config.json ] || fail 'Dart dependencies missing; see README setup.'
fi
if [ "$check_functions" -eq 1 ] || [ "$check_rules" -eq 1 ]; then
  require_command node
  require_command npm
  check_expected_node="$(node -p "require('./functions/package.json').engines.node")"
  [ "$(cat .node-version)" = "$check_expected_node" ] ||
    fail '.node-version and functions/package.json engines.node must agree.'
  check_actual_node="$(node -p 'process.versions.node.split(".")[0]')"
  [ "$check_actual_node" = "$check_expected_node" ] ||
    fail "Functions requires Node $check_expected_node; active major is $check_actual_node. Switch Node before retrying."
  [ -d functions/node_modules ] || fail 'Functions dependencies missing; see README setup.'
fi
if [ "$check_rules" -eq 1 ]; then
  if ! command -v firebase >/dev/null 2>&1 && [ ! -x functions/node_modules/.bin/firebase ]; then
    fail 'Firebase CLI missing; see README setup.'
  fi
  require_command java
fi
if [ "$check_hosting" -eq 1 ]; then
  require_command node
fi

printf 'Tracked diff base: %s\n' "$check_base"
run git -c core.fsmonitor=false diff --check "$check_base" -- .
run bash -n scripts/check.sh

if [ "$check_flutter" -eq 1 ]; then
  # NUL-delimited paths preserve spaces/newlines. Git errors must stop the gate.
  check_paths="$(mktemp "${TMPDIR:-/tmp}/cheria-check.XXXXXX")"
  trap 'rm -f "$check_paths"' EXIT
  git -c core.fsmonitor=false diff --name-only --diff-filter=ACMRT -z "$check_base" -- '*.dart' > "$check_paths"
  git -c core.fsmonitor=false ls-files --others --exclude-standard -z -- '*.dart' >> "$check_paths"
  check_dart_files=()
  while IFS= read -r -d '' check_path; do
    [ ! -L "$check_path" ] || fail "Review Dart symlink before formatting: $check_path"
    if [ -f "$check_path" ]; then
      check_dart_files+=("$check_path")
    fi
  done < "$check_paths"
  if [ "${#check_dart_files[@]}" -gt 0 ]; then
    run dart format --output=none --set-exit-if-changed -- "${check_dart_files[@]}"
  else
    printf '\nNo changed/new Dart files to format. Analysis and tests still run.\n'
  fi
  run flutter analyze --no-pub
  run flutter test --no-pub
fi
if [ "$check_functions" -eq 1 ]; then
  run npm --prefix functions run lint
  run npm --prefix functions test
fi
if [ "$check_rules" -eq 1 ]; then
  run npm --prefix functions run test:rules
fi
if [ "$check_hosting" -eq 1 ]; then
  run node --test test/hosting/*.mjs
fi

printf '\nSelected automated checks passed. REVIEW and human approval remain.\n'
