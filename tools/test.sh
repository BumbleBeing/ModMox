#!/usr/bin/env bash
# Runs the test suite headless.
#
# Usage:
#   tools/test.sh                 the whole suite, split across parallel Godot processes
#   tools/test.sh --quick         only the tests near what git says changed, in parallel
#   tools/test.sh --jobs=N        set how many processes at once (default: half the cores, at
#                                 most 8, and no more than tools/guarded.sh's CPU cap allows)
#   tools/test.sh --serial        the whole suite in one process, as it always ran
#   tools/test.sh -gselect=x ...  any GUT options: passed through to one process, as before
#
# Set GODOT to the Godot 4.7.2 executable if it is not on PATH as "godot".
#
# A parallel run packs the test files into batches of about 45 seconds by how long each took
# last time, and runs each batch in a Godot process of its own, the longest first, so the
# processes finish together and each one gives its memory back when its batch is done. A
# batch starts only while the memory the running batches took last time leaves room for its
# own (both kept in .godot/test_times.tsv), under a budget set by tools/guarded.sh's memory
# cap and the memory the machine has free. Each running process has its own user:// (in
# .godot/test_shards/), since tests write settings, key bindings and the frame cache there.
# Each run's output stays in .godot/test_runs/ until five newer runs have replaced it.
set -euo pipefail

GODOT="${GODOT:-godot}"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TIMES_FILE="$PROJECT_DIR/.godot/test_times.tsv"
SHARD_HOME="$PROJECT_DIR/.godot/test_shards"
# The suite's folders, as .gutconfig.json lists them.
SUITE_DIRS=(addons/modmox_rules/tests addons/modmox_ai/tests tests)

if ! command -v "$GODOT" >/dev/null 2>&1; then
	echo "Godot not found. Set GODOT=/path/to/Godot_v4.7.2-stable_linux.x86_64" >&2
	exit 127
fi

mode=parallel
jobs=""
gut_args=()
for arg in "$@"; do
	case "$arg" in
		--quick) mode=quick ;;
		--serial) mode=serial ;;
		--jobs=*) jobs="${arg#--jobs=}" ;;
		*) gut_args+=("$arg") ;;
	esac
done
# GUT options choose their own tests, so they run in one process as they always did.
if [ "${#gut_args[@]}" -gt 0 ]; then
	if [ "$mode" = quick ]; then
		echo "--quick picks its own tests; it cannot be used with GUT options." >&2
		exit 2
	fi
	mode=serial
fi

# Refresh the import cache and global class registry so new class_names resolve.
"$GODOT" --headless --path "$PROJECT_DIR" --import >/dev/null 2>&1 || true

# Bake every card Frame afresh, so the suite tests the baking and not Frames kept on disk.
export MODMOX_FRAME_CACHE=off

# Each run keeps its work (each process's file list, output and results) in a folder of its
# own under .godot/test_runs/, so a run that is killed or stopped still leaves its output to
# read. The newest five are kept.
RUNS_DIR="$PROJECT_DIR/.godot/test_runs"
mkdir -p "$RUNS_DIR"
WORK="$(mktemp -d "$RUNS_DIR/$(date +%Y-%m-%dT%H.%M.%S)-XXXX")"
ls -1dt "$RUNS_DIR"/*/ | tail -n +6 | xargs -r rm -rf

# GUT runs this once a process's tests are done: it takes what Godot would otherwise count
# as leaked when it quits (conventions, "The run ends clean").
END_CLEAN=res://tests/support/end_clean.gd

if [ "$mode" = serial ]; then
	# A run that leaks fails, even when every test passed (conventions, "The run ends clean").
	status=0
	"$GODOT" --headless --path "$PROJECT_DIR" -s res://addons/gut/gut_cmdln.gd \
		-gpost_run_script="$END_CLEAN" "${gut_args[@]}" 2>&1 | tee "$WORK/out" || status=$?
	"$PROJECT_DIR/tools/leak_check.sh" "$WORK/out" || status=1
	exit "$status"
fi

cd "$PROJECT_DIR"

# Every test file in the given folders (or the files themselves), as res:// paths.
test_files_in() {
	local path
	for path in "$@"; do
		if [ -f "$path" ]; then
			echo "res://$path"
		elif [ -d "$path" ]; then
			find "$path" -name 'test_*.gd' -type f | sed 's|^|res://|'
		fi
	done
}

# The test folders or files a changed path is tested by, for --quick.
tests_for_change() {
	local path="$1"
	case "$path" in
		*.md | *.uid | *.import | docs/* | */docs/* | .claude/*) return ;;
	esac
	# A test file runs itself; a helper beside tests runs that folder.
	case "$path" in
		tests/* | addons/modmox_rules/tests/* | addons/modmox_ai/tests/*)
			case "$(basename "$path")" in
				test_*.gd) echo "$path" ;;
				*) dirname "$path" ;;
			esac
			return
			;;
	esac
	case "$path" in
		# The AI plays through the engine, so an engine change runs the AI's tests too.
		addons/modmox_rules/*) echo addons/modmox_rules/tests; echo addons/modmox_ai/tests ;;
		addons/modmox_ai/*) echo addons/modmox_ai/tests ;;
		ui/*/*)
			local area="${path#ui/}"
			area="${area%%/*}"
			if [ -d "tests/ui/$area" ]; then echo "tests/ui/$area"; else echo tests/ui; fi
			;;
		ui/*) echo tests/ui ;;
		content/*) echo tests/content ;;
		run/*) echo tests/run ;;
		tools/*) echo tests/tools ;;
	esac
}

if [ "$mode" = quick ]; then
	changed="$(git status --porcelain --untracked-files=all | sed -E 's/^.. //; s/.* -> //')"
	targets="$(while IFS= read -r path; do [ -n "$path" ] && tests_for_change "$path"; done <<<"$changed" | sort -u)"
	if [ -z "$targets" ]; then
		echo "Nothing git shows as changed has tests near it. Run tools/test.sh for the whole suite."
		exit 0
	fi
	# The conventions' checks (static typing, naming) are quick and hold over every file.
	targets="$targets"$'\n'"addons/modmox_rules/tests/conventions"
	echo "Quick run over:"
	sed 's/^/  /' <<<"$targets"
	mapfile -t target_list <<<"$targets"
	test_files_in "${target_list[@]}" | sort -u >"$WORK/files"
else
	test_files_in "${SUITE_DIRS[@]}" | sort -u >"$WORK/files"
fi

file_count="$(wc -l <"$WORK/files")"
if [ "$file_count" -eq 0 ]; then
	echo "No test files found." >&2
	exit 1
fi

if [ -z "$jobs" ]; then
	jobs=$(($(nproc) / 2))
	[ "$jobs" -gt 8 ] && jobs=8
	# Under tools/guarded.sh, no more processes than its CPU cap has cores.
	cpu_cap="${GUARD_CPU:-}"
	cpu_cap="${cpu_cap%\%}"
	if [[ "$cpu_cap" =~ ^[0-9]+$ ]] && [ "$cpu_cap" -ge 100 ] && [ "$jobs" -gt $((cpu_cap / 100)) ]; then
		jobs=$((cpu_cap / 100))
	fi
fi
[ "$jobs" -lt 1 ] && jobs=1

# The memory the processes may take together, in MB: three quarters of the guard's cap
# (tools/guarded.sh passes GUARD_MEM on), and never more than half of what the machine has
# free as the run starts.
budget_mb=$(awk '/^MemAvailable:/ { print int($2 / 1024 / 2) }' /proc/meminfo)
if [[ "${GUARD_MEM:-}" =~ ^[0-9.]+[KMGT]?$ ]]; then
	guard_mb=$(awk -v v="$GUARD_MEM" 'BEGIN {
		n = v + 0; u = substr(v, length(v))
		mb = (u == "K") ? n / 1024 : (u == "M") ? n : (u == "G") ? n * 1024 : (u == "T") ? n * 1048576 : n / 1048576
		print int(mb * 3 / 4)
	}')
	[ "$guard_mb" -lt "$budget_mb" ] && budget_mb="$guard_mb"
fi

# Group the files into batches, each run by a Godot process of its own. A process keeps the
# most memory any of its tests took until it quits (test_deckbuilder_screen.gd takes 2.4 GB), so
# a whole share of the suite in one process ends up holding the peak of its heaviest file;
# quitting after about BATCH_SECONDS of tests gives that memory back. Files are packed
# longest first, so one that takes BATCH_SECONDS or more runs alone. A batch is expected to
# take as long as its files took last time, plus the time a process takes to start and quit,
# and as much memory as the most any of its files' batches took last time. A file not run
# before counts as two seconds and UNKNOWN_MB.
BATCH_SECONDS=45
UNKNOWN_MB=500
STARTUP_SECONDS=2
touch "$TIMES_FILE"
awk -F'\t' -v unknown="$UNKNOWN_MB" '
	FILENAME == ARGV[1] { time[$1] = $2; mem[$1] = $3; next }
	{ t = ($0 in time) ? time[$0] : 2.0; m = ($0 in mem && mem[$0] != "") ? mem[$0] : unknown; print t "\t" m "\t" $0 }
' "$TIMES_FILE" "$WORK/files" | sort -t$'\t' -k1,1gr | awk -F'\t' -v work="$WORK" -v limit="$BATCH_SECONDS" \
	-v startup="$STARTUP_SECONDS" '
	{
		t = $1 + 0; m = $2 + 0
		b = -1
		for (i = 0; i < n; i++) if (secs[i] + t <= limit) { b = i; break }
		if (b < 0) { b = n++; secs[b] = 0; mem[b] = 0 }
		secs[b] += t
		if (m > mem[b]) mem[b] = m
		print $3 > (work "/batch_" b ".list")
	}
	END { for (i = 0; i < n; i++) printf "%d\t%.1f\t%d\n", i, secs[i] + startup, mem[i] }
' >"$WORK/batches"

# The longest batch first.
mapfile -t queue < <(sort -t$'\t' -k2,2gr "$WORK/batches")
batch_count="${#queue[@]}"
[ "$jobs" -gt "$batch_count" ] && jobs="$batch_count"

# Each batch's peak memory, when GNU time is there to measure it.
if /usr/bin/time -f %M -o /dev/null true 2>/dev/null; then
	measured() { local out="$1"; shift; /usr/bin/time -f %M -o "$out" "$@"; }
else
	measured() { shift; "$@"; }
fi

# Runs batch $1 with slot $2's user:// .
run_batch() {
	local id="$1" slot="$2" code=0
	mkdir -p "$SHARD_HOME/$slot"
	XDG_DATA_HOME="$SHARD_HOME/$slot" measured "$WORK/batch_$id.mem" "$GODOT" --headless --path "$PROJECT_DIR" \
		-s res://addons/gut/gut_cmdln.gd -gconfig= -gexit -glog=1 \
		-gpost_run_script="$END_CLEAN" \
		-gtest="$(paste -sd, "$WORK/batch_$id.list")" \
		-gjunit_xml_file="$WORK/batch_$id.xml" >"$WORK/batch_$id.log" 2>&1 || code=$?
	echo "$code" >"$WORK/batch_$id.status"
}

# Keeps how long each file of batch $1 took, and the batch's peak memory in MB, for batching
# the next run. It is kept as each batch is done, so a run stopped partway still informs the
# next. A file whose batch was not measured keeps the peak it had.
keep_times() {
	local id="$1" peak_kb peak_mb=""
	[ -f "$WORK/batch_$id.xml" ] || return 0
	peak_kb="$(tail -n 1 "$WORK/batch_$id.mem" 2>/dev/null || true)"
	if [[ "$peak_kb" =~ ^[0-9]+$ ]]; then peak_mb=$((peak_kb / 1024)); fi
	{ grep -oE '<testsuite name="[^"]*"[^>]*time="[0-9.]+"' "$WORK/batch_$id.xml" || true; } |
		sed -E "s/<testsuite name=\"([^\"]*)\".*time=\"([0-9.]+)\"/res:\/\/\1\t\2\t$peak_mb/" >"$WORK/new_times"
	awk -F'\t' '
		FILENAME == ARGV[1] { t[$1] = $2; m[$1] = $3; next }
		!($1 in t) { print; next }
		m[$1] == "" { m[$1] = $3 }
		END { for (k in t) print k "\t" t[k] (m[k] == "" ? "" : "\t" m[k]) }
	' "$WORK/new_times" "$TIMES_FILE" | sort >"$WORK/times" && mv "$WORK/times" "$TIMES_FILE"
}

echo "Running $file_count test files in $batch_count batches, $jobs at a time within $budget_mb MB; each one's output is kept in ${WORK#"$PROJECT_DIR"/}/"
start=$SECONDS
free_slots=($(seq 0 $((jobs - 1))))
declare -A batch_of=() mem_of=() slot_of=()
running_mb=0
finished=0
while [ "${#queue[@]}" -gt 0 ] || [ "${#batch_of[@]}" -gt 0 ]; do
	# Start the longest batch left while a process is free and the memory the running batches
	# took last time leaves room for its own. With nothing running, it starts whatever it took.
	while [ "${#queue[@]}" -gt 0 ] && [ "${#free_slots[@]}" -gt 0 ]; do
		IFS=$'\t' read -r id _ mb <<<"${queue[0]}"
		if [ "${#batch_of[@]}" -gt 0 ] && [ $((running_mb + mb)) -gt "$budget_mb" ]; then
			break
		fi
		slot="${free_slots[0]}"
		free_slots=("${free_slots[@]:1}")
		run_batch "$id" "$slot" &
		batch_of[$!]="$id"
		mem_of[$!]="$mb"
		slot_of[$!]="$slot"
		running_mb=$((running_mb + mb))
		queue=("${queue[@]:1}")
	done
	pid=""
	wait -n -p pid "${!batch_of[@]}" || true
	if [ -z "$pid" ]; then
		echo "Lost track of the test processes." >&2
		exit 1
	fi
	id="${batch_of[$pid]}"
	running_mb=$((running_mb - mem_of[$pid]))
	free_slots+=("${slot_of[$pid]}")
	unset "batch_of[$pid]" "mem_of[$pid]" "slot_of[$pid]"
	keep_times "$id"
	finished=$((finished + 1))
	# GUT prints no "Failing Tests" line when none failed.
	failing="$(grep -aE '^Failing Tests' "$WORK/batch_$id.log" | grep -oE '[0-9]+' || echo 0)"
	echo "  $finished of $batch_count batches done after $((SECONDS - start)) s ($failing failing)"
done

# Each batch's full output, in turn.
status=0
for ((id = 0; id < batch_count; id++)); do
	echo
	echo "=============== batch $((id + 1)) of $batch_count ==============="
	cat "$WORK/batch_$id.log"
	[ "$(cat "$WORK/batch_$id.status" 2>/dev/null || echo 1)" = 0 ] || status=1
	# A run that leaks fails, even when every test passed (conventions, "The run ends clean").
	"$PROJECT_DIR/tools/leak_check.sh" "$WORK/batch_$id.log" || status=1
done

# One summary for the whole run.
sum() { cat "$WORK"/batch_*.log | grep -aE "^$1 " | grep -oE '[0-9]+' | awk '{ s += $1 } END { print s + 0 }'; }
echo
echo "=============== all $batch_count batches ==============="
echo "Scripts        $(sum Scripts)"
echo "Tests          $(sum Tests)"
echo "Passing Tests  $(sum 'Passing Tests')"
echo "Failing Tests  $(sum 'Failing Tests')"
echo "Wall time      $((SECONDS - start)) s"
failed_scripts="$(cat "$WORK"/batch_*.xml 2>/dev/null | grep -oE '<testsuite name="[^"]*"[^>]*failures="[1-9][0-9]*"' |
	sed -E 's/<testsuite name="([^"]*)".*/res:\/\/\1/' | sort -u || true)"
if [ -n "$failed_scripts" ]; then
	echo "Scripts with failing tests:"
	sed 's/^/  /' <<<"$failed_scripts"
fi
for ((id = 0; id < batch_count; id++)); do
	if ! grep -aqE '^Tests ' "$WORK/batch_$id.log"; then
		echo "Batch $((id + 1)) did not finish its run; see its output above. It ran:"
		sed 's/^/  /' "$WORK/batch_$id.list"
		status=1
	fi
done
if [ "$mode" = quick ]; then
	echo "This was a quick run. Run tools/test.sh for the whole suite before committing."
fi
exit "$status"
