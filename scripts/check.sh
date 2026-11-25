#!/usr/bin/env bash
# Explicit local gates. Compatible with macOS Bash 3.2; no installs or deploys.
set -euo pipefail

usage() {
  cat <<'HELP'
Usage: ./scripts/check.sh [--base REF] docs|flutter|all [...]

  docs       Git whitespace check and this script's Bash syntax only.
  flutter    Check changed/new Dart formatting, analyze and run Flutter tests.
  all        Run common checks and the Flutter profile (not native builds or manual QA).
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

while [ "$#" -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --base)
      [ "$#" -ge 2 ] || fail '--base requires a commit/ref.'
      case "$2" in -*) fail '--base requires a commit/ref, not an option.' ;; esac
      check_base="$2"
      shift 2
      continue
      ;;
    docs) ;;
    flutter) check_flutter=1 ;;
    all) check_flutter=1 ;;
    *) fail "Unknown profile/option: $1 (use --help)" ;;
  esac
  check_selected=1
  shift
done
[ "$check_selected" -eq 1 ] || { usage >&2; exit 2; }

# Check prerequisites for every selected profile before starting any suite.
require_command git
# Avoid depending on a host fsmonitor daemon from a sandboxed agent session.
if ! check_resolved_base="$(git -c core.fsmonitor=false rev-parse --verify --end-of-options "${check_base}^{commit}" 2>/dev/null)"; then
  fail "Base must resolve to an existing commit: $check_base"
fi
check_base="$check_resolved_base"
if [ "$check_flutter" -eq 1 ]; then
  require_command dart
  require_command flutter
  [ -f .dart_tool/package_config.json ] || fail 'Dart dependencies missing; run flutter pub get (see README).'
fi

printf 'Tracked diff base: %s\n' "$check_base"
run git -c core.fsmonitor=false diff --check "$check_base" -- .
run bash -n scripts/check.sh

if [ "$check_flutter" -eq 1 ]; then
  # NUL-delimited paths preserve spaces/newlines. Git errors must stop the gate.
  check_paths="$(mktemp "${TMPDIR:-/tmp}/multiverse-check.XXXXXX")"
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

printf '\nSelected automated checks passed. REVIEW and human approval remain.\n'
