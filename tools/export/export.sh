#!/usr/bin/env bash
# Exports the playtest builds (milestone 20): build/linux/ModMox.x86_64 and
# build/windows/ModMox.exe, each a release build with its pck embedded and LICENSES.txt
# beside it. Card and token art is gitignored, so it refuses to export until every card and
# token has its art: run tools/art/fetch_art.gd first. That art is imported lossy, as WebP at
# its lossy_quality, where every other texture stays lossless: imported lossless, the
# JPGs' 60 MB took 400 MB of each build. Its .import files are gitignored and made with the
# project's defaults, so each export sets any still lossless to lossy and imports again,
# which also catches art fetched since the last export. The Discord webhook Run Logs are
# shared to (milestone 21) is gitignored too, in config/run_log_webhook.txt: without it the
# build exports, but shares nothing, and it says so. So are the Pause Menu's reports'
# (milestone 28): config/bug_report_webhook.txt and config/misplay_report_webhook.txt, each
# a Discord Forum channel's webhook, and config/discord_server_id.txt for Open thread.
#
#   GODOT=~/Desktop/Godot_v4.7.2-stable_linux.x86_64 tools/export/export.sh
#   tools/export/export.sh --linux-only    the Linux build alone
set -euo pipefail
cd "$(dirname "$0")/../.."
: "${GODOT:?Set GODOT to the Godot 4.7.2 binary.}"

platforms=(linux windows)
for arg in "$@"; do
	case "$arg" in
		--linux-only) platforms=(linux) ;;
		*) echo "Unknown option: $arg" >&2; exit 2 ;;
	esac
done

missing=()
for card in content/cards/*/*.tres; do
	[[ -f "content/art/$(basename "$card" .tres).jpg" ]] || missing+=("$card")
done
for token in content/tokens/*.tres; do
	[[ -f "content/art/tokens/$(basename "$token" .tres).jpg" ]] || missing+=("$token")
done
if (( ${#missing[@]} > 0 )); then
	echo "No art for:" >&2
	printf '  %s\n' "${missing[@]}" >&2
	echo "Run: \$GODOT --headless --path . -s res://tools/art/fetch_art.gd" >&2
	exit 1
fi

if [[ ! -s config/run_log_webhook.txt ]]; then
	echo "Warning: no config/run_log_webhook.txt, so this build will share no Run Logs." >&2
	echo "Put the Discord webhook's address in it to have playtesters' runs posted." >&2
fi
for report in "bug_report_webhook.txt:Report a Bug" "misplay_report_webhook.txt:Report Dumb AI"; do
	if [[ ! -s config/${report%%:*} ]]; then
		echo "Warning: no config/${report%%:*}, so this build will not offer ${report#*:}." >&2
		echo "Put the address of its Forum channel's Discord webhook in it." >&2
	fi
done
if [[ ! -s config/discord_server_id.txt ]]; then
	echo "Warning: no config/discord_server_id.txt, so a report's Open thread will lead nowhere." >&2
	echo "Put the ID of the Discord server the reports' Forum channels are on in it." >&2
fi

engine=$("$GODOT" --version | grep -oE '^[0-9]+(\.[0-9]+)+\.[a-z0-9]+')
templates="$HOME/.local/share/godot/export_templates/$engine"
for platform in "${platforms[@]}"; do
	case "$platform" in
		linux) template=linux_release.x86_64 ;;
		windows) template=windows_release_x86_64.exe ;;
	esac
	if [[ ! -f "$templates/$template" ]]; then
		echo "No $template in $templates: install the export templates from the editor" >&2
		echo "(Editor > Manage Export Templates > Download and Install)." >&2
		exit 1
	fi
done

rm -rf build/linux build/windows
mkdir -p build
# So that Godot never imports a build, or carries one into the next.
touch build/.gdignore
"$GODOT" --headless --path . --import
mapfile -t lossless < <(grep -l '^compress/mode=0$' content/art/*.jpg.import content/art/tokens/*.jpg.import || true)
if (( ${#lossless[@]} > 0 )); then
	sed -i 's/^compress\/mode=0$/compress\/mode=1/' "${lossless[@]}"
	echo "Set ${#lossless[@]} card and token pictures to lossy import."
	"$GODOT" --headless --path . --import
fi
for platform in "${platforms[@]}"; do
	case "$platform" in
		linux) preset="Linux"; file=ModMox.x86_64 ;;
		windows) preset="Windows Desktop"; file=ModMox.exe ;;
	esac
	mkdir -p "build/$platform"
	"$GODOT" --headless --path . --export-release "$preset" "$PWD/build/$platform/$file"
	if [[ ! -s "build/$platform/$file" ]]; then
		echo "The $preset export made nothing." >&2
		exit 1
	fi
	"$GODOT" --headless --path . -s res://tools/export/licenses.gd -- "$PWD/build/$platform/LICENSES.txt"
done
echo "Exported $(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot) for ${platforms[*]}."
