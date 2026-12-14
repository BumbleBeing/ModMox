class_name PatchLoader
extends Node
## Loads the installed Patch over this executable's own pack (game ADR 0132): a pack of the
## files changed since this build's Release, built against that Release's executable, so a
## playtester plays each version of a Release without downloading the game again.
##
## It is the first autoload, and Godot runs its _init() before it loads any other autoload or
## the main scene; only the resource loaders and savers a class_name registers, and the
## project's theme with its font, are loaded earlier. It names no other class of the game, so that nothing a Patch may change is loaded
## before the Patch is. A change to this file needs a Release: it always runs from the
## executable's own pack.

## The folder Patches are kept under. Each Release keeps its Patch in a folder of its own,
## named by its version, so Releases unzipped side by side, which share the user directory,
## never touch each other's.
const FOLDER: String = "user://patches/"
## The Patch's pack, in its Release's folder.
const PACK: String = "patch.pck"
## The record of the Patch, in its Release's folder: the Release it was built against
## ("base"), its version, whether a launch with it has yet to reach the main menu
## ("starting") with that launch's process ("pid") and when it began ("since"), how many
## starts in a row before it never did ("strikes"), and the versions that broke a start
## ("failed"), which are never loaded or fetched again.
const RECORD: String = "patch.json"
## How many starts in a row must never reach the main menu before the Patch is blamed for
## breaking the game's start. One alone may be the player closing the window as it loads, or
## a crash that was not the Patch's.
const STRIKES: int = 2
## How long a launch may take to reach the main menu before its note means it never will,
## even while a process of its id may be running: an id is used again after a restart, and
## where there is no /proc whether the process runs can't be told at all. A broken Patch is
## loaded again only by a launch within this long of the first it broke.
const START_SECONDS: float = 60.0
## How many times the record is put in its place before writing it fails, and how long
## between.
const RENAME_ATTEMPTS: int = 10
const RENAME_WAIT_MSEC: int = 20
## The project setting that names the version played. Godot reads project settings from the
## executable's own pack before any Patch is loaded, so it names the Release until play()
## sets it.
const VERSION_SETTING: String = "application/config/version"
## Only an exported build has the first feature, and only a playtest export the second, the
## custom feature the main menu also checks.
const EXPORTED_FEATURE: String = "template"
const PLAYTEST_FEATURE: String = "playtest"

## The version this executable was built as: its Release, which a Patch never changes. The
## updater asks for the Patches of this Release.
static var base_version: String = ""
## The version of the Patch loaded at this launch, or "" when none was.
static var patch_version: String = ""
## The folder Patches are kept under. Tests use another.
static var folder: String = FOLDER


func _init() -> void:
	load_patch(Callable(OS, "has_feature"), Callable(ProjectSettings, "load_resource_pack"),
		Callable(ProjectSettings, "get_global_class_list"), PatchLoader._register_loader)


## Loads this Release's installed Patch, when [param has_feature] says the build is an
## exported playtest build, with [param load_pack], and plays its version. Godot registers the
## resource loaders a class_name names before any autoload runs, so each one new in the
## Patch, found by comparing [param class_list] before and after, is handed to
## [param register_loader].
static func load_patch(has_feature: Callable, load_pack: Callable, class_list: Callable,
		register_loader: Callable) -> void:
	base_version = str(ProjectSettings.get_setting(VERSION_SETTING, ""))
	patch_version = ""
	if not may_load_patches(has_feature):
		return
	var known: Array[Dictionary] = class_list.call()
	patch_version = start(folder_of(folder, base_version), base_version, load_pack, PatchLoader.may_be_running)
	if patch_version == "":
		return
	for path: String in new_loader_paths(known, class_list.call()):
		register_loader.call(path)
	play(patch_version)


## Whether a build with the features [param has_feature] answers loads Patches: only an
## exported playtest build does, never the editor, the tests or a developer build.
static func may_load_patches(has_feature: Callable) -> bool:
	return has_feature.call(EXPORTED_FEATURE) and has_feature.call(PLAYTEST_FEATURE)


## The folder under [param root] that the Release [param base] keeps its Patch in.
static func folder_of(root: String, base: String) -> String:
	return root + base + "/"


## Loads the Patch installed in [param patch_folder] with [param load_pack] when it was built
## against [param base], and returns its version, or "" when none was loaded. A record that
## can't be read, or names another Release, is deleted with its Patch. A version that broke a
## start is never loaded again. A Patch whose last STRIKES starts in a row never reached the
## main menu, or that won't load, is deleted and its version recorded as one that broke a
## start. A start counts so unless it may still be going on in another process, as
## [param is_running] tells by its id, and began less than START_SECONDS ago. A Patch whose
## note can't be written is not loaded, and is kept for the next launch.
static func start(patch_folder: String, base: String, load_pack: Callable, is_running: Callable) -> String:
	_recover_record(patch_folder)
	var record: Dictionary = record_in(patch_folder)
	if record.is_empty() or record["base"] != base:
		_delete_patch(patch_folder)
		return ""
	if record["version"] in failed_versions(patch_folder):
		_remove(patch_folder + PACK)
		return ""
	if not FileAccess.file_exists(patch_folder + PACK):
		return ""
	if record["starting"]:
		# A note dated ahead of the clock, which was put back since, never ended either.
		var age: float = Time.get_unix_time_from_system() - float(record.get("since", 0.0))  # Read from JSON: any type.
		if is_running.call(int(record.get("pid", 0))) and age >= 0.0 and age < START_SECONDS:
			# A second launch while the first is still starting: neither has broken a start.
			return record["version"] if load_pack.call(patch_folder + PACK) else ""
		# The last start never reached the main menu.
		var strikes: int = int(record.get("strikes", 0)) + 1  # Read from JSON: any type.
		if strikes >= STRIKES:
			_fail(patch_folder, record)
			return ""
		record["strikes"] = strikes
	record["starting"] = true
	record["pid"] = OS.get_process_id()
	record["since"] = Time.get_unix_time_from_system()
	# Without the note, a Patch that breaks the game's start would break every start.
	if not _write_record(patch_folder, record):
		return ""
	if not load_pack.call(patch_folder + PACK):
		_fail(patch_folder, record)
		return ""
	return record["version"]


## Clears the note that a launch with the Patch in [param patch_folder] has yet to reach the
## main menu, and forgives the starts before it that never did.
static func clear_starting(patch_folder: String) -> void:
	var record: Dictionary = record_in(patch_folder)
	if record.is_empty() or not record["starting"]:
		return
	_end_starting(record)
	_write_record(patch_folder, record)


## Called once the main menu has opened, or gone on where the command line asked: a launch
## that loaded a Patch has reached it. A launch that loaded none writes nothing, so a
## developer build sharing the user directory never clears an exported build's note.
static func reached_main_menu() -> void:
	if patch_version != "":
		clear_starting(folder_of(folder, base_version))


## Plays [param version]: the version the main menu, a saved run, the Run Log, the reports
## and the Frame cache name, which all read the version setting.
static func play(version: String) -> void:
	ProjectSettings.set_setting(VERSION_SETTING, version)


## The record of the Patch in [param patch_folder], or an empty Dictionary when there is none
## or it can't be read.
static func record_in(patch_folder: String) -> Dictionary:
	return _record_from(patch_folder + RECORD)


## The record in the file at [param path], or an empty Dictionary when there is none or it
## can't be read.
static func _record_from(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return {}
	var data: Dictionary = json.data
	if typeof(data.get("base")) != TYPE_STRING or typeof(data.get("version")) != TYPE_STRING \
			or typeof(data.get("starting")) != TYPE_BOOL or typeof(data.get("failed")) != TYPE_ARRAY:
		return {}
	return data


## The versions recorded in [param patch_folder] as having broken a start.
static func failed_versions(patch_folder: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for version: Variant in record_in(patch_folder).get("failed", []):  # Read from JSON: any type.
		found.append(str(version))
	return found


## The script paths of the resource loaders that [param after], a global class list, names
## and [param before] does not: classes extending ResourceFormatLoader, directly or through
## another class of the list.
static func new_loader_paths(before: Array[Dictionary], after: Array[Dictionary]) -> PackedStringArray:
	var known: Dictionary[StringName, bool] = {}
	for entry: Dictionary in before:
		known[entry["class"]] = true
	var bases: Dictionary[StringName, StringName] = {}
	for entry: Dictionary in after:
		bases[entry["class"]] = entry["base"]
	var found: PackedStringArray = []
	for entry: Dictionary in after:
		if not known.has(entry["class"]) and _extends_loader(entry["class"], bases):
			found.append(entry["path"])
	return found


## Whether a process of id [param pid] may be running. Godot's OS.is_process_running() knows
## only the game's own child processes, never another launch, so this reads /proc where there
## is one, as on Linux, and elsewhere answers that it may be, leaving START_SECONDS to decide.
static func may_be_running(pid: int) -> bool:
	if not DirAccess.dir_exists_absolute("/proc/self"):
		return true
	return pid > 0 and DirAccess.dir_exists_absolute("/proc/%d" % pid)


static func _register_loader(path: String) -> void:
	ResourceLoader.add_resource_format_loader((load(path) as GDScript).new() as ResourceFormatLoader)


static func _extends_loader(class_title: StringName, bases: Dictionary[StringName, StringName]) -> bool:
	var current: StringName = class_title
	while bases.has(current):
		current = bases[current]
	return current == &"ResourceFormatLoader"


## Deletes the Patch and records that its version broke a start.
static func _fail(patch_folder: String, record: Dictionary) -> void:
	_remove(patch_folder + PACK)
	_end_starting(record)
	var failed: Array = record["failed"]  # Read from JSON: untyped.
	if not failed.has(record["version"]):
		failed.append(record["version"])
	_write_record(patch_folder, record)


static func _end_starting(record: Dictionary) -> void:
	record["starting"] = false
	record.erase("pid")
	record.erase("since")
	record.erase("strikes")


## Puts back a record that was written whole beside its file but never put in its place: on
## Windows, Godot removes the old record before it moves the new one in, and the move can
## fail, as while a virus scanner holds the new file.
static func _recover_record(patch_folder: String) -> void:
	var path: String = patch_folder + RECORD
	var writing: String = path + ".writing"
	if FileAccess.file_exists(path) or not FileAccess.file_exists(writing):
		return
	if not _record_from(writing).is_empty():
		DirAccess.rename_absolute(writing, path)


## Deletes the Patch, its record, and a record left half written.
static func _delete_patch(patch_folder: String) -> void:
	for file: String in [PACK, RECORD, RECORD + ".writing"]:
		_remove(patch_folder + file)


static func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


## Writes [param record] whole or not at all: beside its file first, read back, then put in
## its place. A full disk can leave the file written beside it empty without an error.
static func _write_record(patch_folder: String, record: Dictionary) -> bool:
	var path: String = patch_folder + RECORD
	var writing: String = path + ".writing"
	var text: String = JSON.stringify(record, "\t")
	var file: FileAccess = FileAccess.open(writing, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.close()
	if FileAccess.get_file_as_string(writing) != text:
		_remove(writing)
		return false
	# Tried again a few times, as Godot's own safe saving does, since on Windows a virus scanner
	# may hold the new file for a moment.
	for attempt: int in RENAME_ATTEMPTS:
		if DirAccess.rename_absolute(writing, path) == OK:
			return true
		OS.delay_msec(RENAME_WAIT_MSEC)
	return false
