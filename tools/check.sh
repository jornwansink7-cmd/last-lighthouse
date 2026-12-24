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

check() { # one place; prints its findings, returns 1 when something is wrong
	local place="$1"
	echo "== $place"
	if ! rojo build "$place.project.json" -o "$OUT/$place.rbxl" >/dev/null; then
		echo "rojo build failed"
		return 1
	fi
	if [ -z "$DEFS" ]; then
		echo "(no type definitions given: skipping luau-lsp)"
		return 0
	fi
	rojo sourcemap "$place.project.json" -o "$OUT/$place.sourcemap.json" >/dev/null
	# shellcheck disable=SC2086
	luau-lsp analyze --platform=roblox --sourcemap="$OUT/$place.sourcemap.json" \
		--definitions="$DEFS" --ignore="**/Packages/**" ${DIRS[$place]}
}

# The places do not depend on each other: check them at the same time, print them in order.
declare -A PIDS
for place in lobby defense story expedition; do
	check "$place" >"$OUT/$place.log" 2>&1 &
	PIDS[$place]=$!
done
for place in lobby defense story expedition; do
	wait "${PIDS[$place]}" || status=1
	cat "$OUT/$place.log"
done

if [ $status -eq 0 ]; then
	echo "All places OK"
fi
exit $status
