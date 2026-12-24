#!/usr/bin/env bash
# Plays the game headless with simulated input. Three suites run side by side.
# Usage: tests/run.sh [suite...]     Suites: story, save, controls
set -u
cd "$(dirname "$0")/.."
GODOT="${GODOT:-$HOME/Desktop/Godot_v4.8-stable_linux.x86_64}"
# Game time runs as fast as the CPU allows. The cap ends a stuck run early.
MAX_FRAMES=24000
suites=("$@")
[ ${#suites[@]} -eq 0 ] && suites=(story save controls)

logs="$(mktemp -d)"
trap 'rm -rf "$logs"' EXIT

# A fresh clone has no import cache yet.
[ -d .godot/imported ] || "$GODOT" --headless --path . --import >/dev/null 2>&1

pids=()
for suite in "${suites[@]}"; do
	timeout 55 "$GODOT" --headless --fixed-fps 60 --quit-after "$MAX_FRAMES" --path . res://tests/smoke_test.tscn -- "$suite" >"$logs/$suite" 2>&1 &
	pids+=($!)
done

failed=0
for i in "${!suites[@]}"; do
	wait "${pids[$i]}" || failed=1
	log="$logs/${suites[$i]}"
	cat "$log"
	if ! grep -q "^${suites[$i]}: PASS" "$log"; then
		echo "${suites[$i]}: did not pass"
		failed=1
	fi
	# Script errors don't change Godot's exit code, so look for them.
	if grep -qE '(SCRIPT )?ERROR:' "$log"; then
		echo "${suites[$i]}: errors in the log"
		failed=1
	fi
done
exit $failed
