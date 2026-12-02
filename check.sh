#!/usr/bin/env bash
# Imports the project, then runs the headless test suite. Extra arguments go to the runner
# (for example `--slow` or `--only wind`). Exits non-zero on a failed test or any engine error.
cd "$(dirname "$0")" || exit 1

log="$(mktemp)"
trap 'rm -f "$log"' EXIT

godot --headless --audio-driver Dummy --import >"$log" 2>&1
import_status=$?
godot --headless --audio-driver Dummy -s tests/run_all.gd -- "$@" 2>&1 | tee -a "$log"
test_status=${PIPESTATUS[0]}

status=0
if [ "$import_status" -ne 0 ] || [ "$test_status" -ne 0 ]; then
	status=1
fi
if grep -E "SCRIPT ERROR|Parse Error|ERROR:|Failed to load script" "$log" >/dev/null; then
	echo "check.sh: engine errors in output" >&2
	grep -E "SCRIPT ERROR|Parse Error|ERROR:|Failed to load script" "$log" | head -20 >&2
	status=1
fi
if [ "$status" -eq 0 ]; then
	echo "check.sh: OK"
else
	echo "check.sh: FAILED" >&2
fi
exit "$status"
