#!/usr/bin/env bash
# Plays a Tournament (ADR 0123) under tools/guarded.sh, its worker processes sharing the
# guard's caps, and prints its verdict.
#
# Usage:
#   tools/ai/tournament.sh --a=normal --b=easy                   a Mirror Tournament, claiming a gain
#   tools/ai/tournament.sh --a=easy --b=easy --trial=life_danger_threshold=6
#   tools/ai/tournament.sh --pairing=cross --claim=no_loss ...   cross-deck, claiming no loss
#   tools/ai/tournament.sh --name=NAME                           takes up one stopped part way
#
# The options are listed in tools/ai/tournament_runner.gd. Its files, a line for each seed
# played and the report, are kept in .godot/tournaments/NAME/.
#
# Set GODOT to the Godot 4.7.2 executable if it is not on PATH as "godot". GUARD_SECONDS is six
# hours unless set; GUARD_MEM and GUARD_CPU are tools/guarded.sh's own, which fit five workers
# of about 1 GB each.
set -euo pipefail

GODOT="${GODOT:-godot}"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

if [ "${1:-}" != "--guarded" ]; then
	export GUARD_SECONDS="${GUARD_SECONDS:-21600}"
	exec "$PROJECT_DIR/tools/guarded.sh" "$PROJECT_DIR/tools/ai/tournament.sh" --guarded "$@"
fi
shift

if ! command -v "$GODOT" >/dev/null 2>&1; then
	echo "Godot not found. Set GODOT=/path/to/Godot_v4.7.2-stable_linux.x86_64" >&2
	exit 127
fi
# Refresh the import cache and global class registry so new class_names resolve.
"$GODOT" --headless --path "$PROJECT_DIR" --import >/dev/null 2>&1 || true
exec "$GODOT" --headless --path "$PROJECT_DIR" -s res://tools/ai/tournament_runner.gd -- "$@"
