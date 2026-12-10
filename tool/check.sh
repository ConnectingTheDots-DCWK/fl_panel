#!/usr/bin/env bash
# The one definition of green, run by CI and by hand: `bash tool/check.sh`.
# `bash tool/check.sh example` runs only the example's analysis and tests.
#
# Locally the SDK is `fvm flutter` / `fvm dart` (pinned in .fvmrc). CI installs
# that same version and has no fvm, so there it is the one on PATH.
set -euo pipefail
cd "$(dirname "$0")/.."

if [ -n "${CI:-}" ]; then
  dart=(dart)
  flutter=(flutter)
else
  dart=(bash "$PWD/tool/hook.sh" fvm dart)
  flutter=(bash "$PWD/tool/hook.sh" fvm flutter)
fi

# The example is the only thing that exercises the docking end to end, so a
# change in lib/ that breaks it fails here too.
example() {
  (cd example && "${flutter[@]}" pub get && "${flutter[@]}" analyze --fatal-infos && "${flutter[@]}" test)
}

case "${1:-}" in
  example) example; exit ;;
  '') ;;
  *) echo "usage: tool/check.sh [example]" >&2; exit 2 ;;
esac

"${flutter[@]}" pub get
"${dart[@]}" format --output=none --set-exit-if-changed .
"${flutter[@]}" analyze --fatal-infos lib test
"${flutter[@]}" test
example
