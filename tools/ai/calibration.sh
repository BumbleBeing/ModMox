#!/usr/bin/env bash
# Runs a Calibration (ADR 0123) under tools/guarded.sh, its worker processes sharing the guard's
# caps, and prints its report once it is over.
#
# Usage:
#   tools/ai/calibration.sh                    begins one, named for the date and time
#   tools/ai/calibration.sh --name=NAME        takes up one stopped part way, or begins it
#
# The options are listed in tools/ai/calibration_runner.gd. Its files, a folder for each
# Tournament, the report and the AI Profile it offers, are kept in .godot/calibrations/NAME/.
# Progress is kept after every Seed Pair, so stopping it loses at most the Seed Pairs being
# played, and it refuses to share the machine with a test run.
#
# Set GODOT to the Godot 4.7.2 executable if it is not on PATH as "godot". GUARD_SECONDS is a
# week unless set; GUARD_MEM and GUARD_CPU are tools/guarded.sh's own, which fit five workers of
# about 1 GB each.
set -euo pipefail

GODOT="${GODOT:-godot}"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

if [ "${1:-}" != "--guarded" ]; then
	export GUARD_SECONDS="${GUARD_SECONDS:-604800}"
	exec "$PROJECT_DIR/tools/guarded.sh" "$PROJECT_DIR/tools/ai/calibration.sh" --guarded "$@"
fi
shift

if ! command -v "$GODOT" >/dev/null 2>&1; then
	echo "Godot not found. Set GODOT=/path/to/Godot_v4.7.2-stable_linux.x86_64" >&2
	exit 127
fi
# Refresh the import cache and global class registry so new class_names resolve.
"$GODOT" --headless --path "$PROJECT_DIR" --import >/dev/null 2>&1 || true
exec "$GODOT" --headless --path "$PROJECT_DIR" -s res://tools/ai/calibration_runner.gd -- "$@"
