#!/usr/bin/env bash
# Runs a command inside hard limits, so a runaway test or a hung Godot can never take the
# machine down with it: everything it starts shares one memory cap and one CPU cap, and is
# killed together when the cap, the time limit or the command's end is reached.
#
# Usage:
#   tools/guarded.sh tools/test.sh --jobs=4       the whole suite, limited
#   tools/guarded.sh godot --headless ...         any one command
#
# Limits, each overridable in the environment, and passed on to the command (tools/test.sh
# fits its processes to them):
#   GUARD_MEM=6G       memory for the command and all its children together (no swap)
#   GUARD_CPU=600%     CPU: 100% is one core
#   GUARD_SECONDS=600  wall time, after which everything is killed
#
# A command that reaches the memory cap is not killed by it: with no swap the kernel keeps
# evicting the processes' own code to make room, and they stall where they are. So a watcher
# outside the cap stops the command once it has stalled on memory for 30 s, or once the
# machine itself is down to a twentieth of its memory free, and says which limit stopped it.
#
# It refuses to start while another test run, Tournament (tools/ai/tournament.sh) or
# Calibration (tools/ai/calibration.sh) is going, since two at once is what fills the memory.
set -euo pipefail

if pgrep -f 'addons/gut/gut_cmdln\.gd|-s res://tools/ai/(tournament|calibration)_runner\.gd' >/dev/null 2>&1; then
	echo "A test run, Tournament or Calibration is already going (see: pgrep -af 'gut_cmdln|_runner.gd'). Wait for it, or stop it first." >&2
	exit 75
fi

export GUARD_MEM="${GUARD_MEM:-6G}" GUARD_CPU="${GUARD_CPU:-600%}" GUARD_SECONDS="${GUARD_SECONDS:-600}"
unit="modmox-guarded-$$.scope"

# Stops the unit when it stalls on memory or the machine runs short; returns once the unit
# is gone, or this script is.
watch_memory() {
	local cgroup="" stalled=0 short=0 full avail total
	total=$(awk '/^MemTotal:/ { print int($2 / 1024) }' /proc/meminfo)
	while sleep 5; do
		kill -0 "$$" 2>/dev/null || return 0
		if [ -z "$cgroup" ]; then
			cgroup="$(systemctl --user show -p ControlGroup --value "$unit" 2>/dev/null || true)"
			[ -n "$cgroup" ] && cgroup="/sys/fs/cgroup$cgroup"
			continue
		fi
		[ -d "$cgroup" ] || return 0
		full=$(awk '/^full/ { split($2, a, "="); print int(a[2]) }' "$cgroup/memory.pressure" 2>/dev/null || true)
		avail=$(awk '/^MemAvailable:/ { print int($2 / 1024) }' /proc/meminfo)
		if [ "${full:-0}" -ge 50 ]; then stalled=$((stalled + 5)); else stalled=0; fi
		if [ $((avail * 20)) -lt "$total" ]; then short=$((short + 5)); else short=0; fi
		if [ "$stalled" -ge 30 ]; then
			echo "guarded.sh: stopping the command: it has been stalled at its memory cap (GUARD_MEM=$GUARD_MEM) for 30 s." >&2
		elif [ "$short" -ge 15 ]; then
			echo "guarded.sh: stopping the command: the machine is down to $avail MB of free memory." >&2
		else
			continue
		fi
		systemctl --user stop "$unit" || true
		return 0
	done
}

watch_memory &
watcher=$!
start=$SECONDS
status=0
systemd-run --user --scope --quiet --collect --unit="$unit" \
	-p MemoryMax="$GUARD_MEM" -p MemorySwapMax=0 \
	-p CPUQuota="$GUARD_CPU" \
	-p RuntimeMaxSec="$GUARD_SECONDS" \
	-- nice -n 10 "$@" || status=$?
kill "$watcher" 2>/dev/null || true
if [ "$status" -ne 0 ] && [[ "$GUARD_SECONDS" =~ ^[0-9]+$ ]] && [ $((SECONDS - start)) -ge "$GUARD_SECONDS" ]; then
	echo "guarded.sh: the command was stopped at its time limit (GUARD_SECONDS=$GUARD_SECONDS)." >&2
fi
exit "$status"
