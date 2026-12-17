#!/usr/bin/env bash
# Builds all four places with Rojo and type-checks each one with luau-lsp.
# Usage: tools/check.sh <path to globalTypes.d.luau>
#   Get the definitions from https://github.com/JohnnyMorganz/luau-lsp (scripts/globalTypes.d.luau).
set -u
cd "$(dirname "$0")/.."

DEFS="${1:-${LUAU_DEFS:-}}"
OUT="${TMPDIR:-/tmp}/last-lighthouse-check"
mkdir -p "$OUT"
status=0

declare -A DIRS=(
	[lobby]="src/shared src/first src/common src/lobby"
	[defense]="src/shared src/first src/common src/match src/defense"
	[story]="src/shared src/first src/common src/match src/story"
	[expedition]="src/shared src/first src/common src/match src/expedition"
)

for place in lobby defense story expedition; do
	echo "== $place"
	if ! rojo build "$place.project.json" -o "$OUT/$place.rbxl" >/dev/null; then
		echo "rojo build failed"
		status=1
		continue
	fi
	if [ -z "$DEFS" ]; then
		echo "(no type definitions given: skipping luau-lsp)"
		continue
	fi
	rojo sourcemap "$place.project.json" -o "$OUT/$place.sourcemap.json" >/dev/null
	# shellcheck disable=SC2086
	if ! luau-lsp analyze --platform=roblox --sourcemap="$OUT/$place.sourcemap.json" \
		--definitions="$DEFS" --ignore="**/Packages/**" ${DIRS[$place]}; then
		status=1
	fi
done

if [ $status -eq 0 ]; then
	echo "All places OK"
fi
exit $status
