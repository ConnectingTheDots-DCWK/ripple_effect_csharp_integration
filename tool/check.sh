#!/usr/bin/env bash
# The one definition of green, run by the hooks, by CI and by hand.
#
#   bash tool/check.sh                    format, then build and the suite in both variants
#   bash tool/check.sh format             `dotnet format` with the analyzers, checked, never applied
#   bash tool/check.sh pin                engine.json is a signed release (tool/pin-engine.sh --verify)
#   bash tool/check.sh interop            the committed interop is what tool/generate.sh makes of the pinned header
#   bash tool/check.sh test [variant...]  build both frameworks, then the suite per variant (default: both)
#   bash tool/check.sh example <variant>  the console example plays a fixture to its end
#
# The SDK is global.json's. Locally it and every other tool come through
# tool/hook.sh (mise's shims, a user-local ~/.dotnet); in CI (`CI` set) the
# workflow has installed them and they are the ones on PATH.
#
# The suite needs an engine: the release engine.json pins, or
# RIPPLE_ENGINE_TREE naming a checkout. With neither, it is skipped with a
# notice.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1

# Every tool runs as `"${r[@]}" <tool>`. `env` rather than an empty array in
# CI: an empty array under `set -u` is an error in the bash 3.2 macOS ships.
if [[ -n "${CI:-}" ]]; then r=(env); else r=(bash tool/hook.sh); fi

die() {
  echo "check: $*" >&2
  exit 1
}

has_engine() {
  [[ -n "${RIPPLE_ENGINE_TREE:-}" ]] && return 0
  [[ "$("${r[@]}" jq -r '.archives.conformance.sha256' engine.json)" != null ]]
}

engine_or_notice() {
  has_engine && return 0
  echo "::notice::engine.json pins no release and RIPPLE_ENGINE_TREE is unset; skipped the $1."
  return 1
}

format() {
  "${r[@]}" dotnet format RippleFx.sln --verify-no-changes --exclude src/RippleFx.Engine/Interop/
}

interop() {
  "${r[@]}" bash tool/generate.sh
  git diff --exit-code -- src/RippleFx.Engine/Interop tests/RippleFx.Engine.Tests/layout.json \
    || die "Native.g.cs or layout.json is not what tool/generate.sh makes of the pinned header"
}

test_variants() {
  engine_or_notice tests || return 0
  "${r[@]}" dotnet build src/RippleFx.Engine -c Release
  local variant
  for variant in "$@"; do
    "${r[@]}" dotnet test tests/RippleFx.Engine.Tests -c Release -p:RippleVariant="$variant"
  done
}

# printf, not yes: under pipefail, yes ends by SIGPIPE.
example() {
  local variant=${1:?usage: check.sh example <python|no-python>} played
  engine_or_notice example || return 0
  played=$(printf '1\n%.0s' $(seq 50) \
    | "${r[@]}" dotnet run --project examples/ConsolePlayer -c Release -p:RippleVariant="$variant" \
      -- out/engine/conformance/fixtures/the-choir/bundle)
  echo "$played"
  grep -q "The end" <<< "$played" || die "the example did not play the-choir to its end"
}

case "${1:-all}" in
  all)
    format
    test_variants python no-python
    ;;
  format) format ;;
  pin) bash tool/pin-engine.sh --verify ;;
  interop) interop ;;
  test)
    shift
    if [[ $# -eq 0 ]]; then set -- python no-python; fi
    test_variants "$@"
    ;;
  example) example "${2:-}" ;;
  *) die "unknown step '$1'; see the header of tool/check.sh" ;;
esac
