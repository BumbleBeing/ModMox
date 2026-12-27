class_name SavedRun
extends RefCounted
## A run saved as a snapshot (ADR 0074): everything the Run holds, the Screen it was saved
## on and where the Deckbox's Close led from there, in a JSON file that names its format and
## the build that wrote it. A build loads only its own format: there is no migration while
## the format still changes from one playtest build to the next. Content is named by its
## path, so a change to Content applies to a loaded run, and every path it names is loaded
## with content_at(), which reads a Card Definition's old .tres path as its .card.

## Where the game keeps its saved run. Tests use another.
const PATH: String = "user://saves/run.json"
## Bump it whenever a change would make an older snapshot load wrongly. 2: the Armor held
## and Worn (milestone 23). 3: the Potions held (milestone 24). 4: the stock of the Store the
## Hero stands on (milestone 24). 5: the Workshop's, and whether its Duplication is used
## (milestone 25).
const FORMAT: int = 5
## The folders whose Card Definitions were .tres files until they became Card Specs (engine
## ADR 0130), which an older snapshot or Run Log may name.
const CARD_SPEC_FOLDERS: Array[String] = ["res://content/cards/", "res://content/potions/", "res://content/emblems/",
	"res://content/tokens/"]
## The project setting that names the build's version (milestone 20).
const VERSION_SETTING: String = "application/config/version"
## The file a snapshot is written to before it is put in its place.
const WRITING: String = ".writing"
## Putting the new file in place is tried again a few times, as Profile does, since on Windows a
## virus scanner may hold it for a moment.
const RENAME_ATTEMPTS: int = 10
const RENAME_WAIT_MSEC: int = 20

var run: Run = null
## The Screen the run was saved on, which Continue opens.
var screen: RunFlow.Screen = RunFlow.Screen.STAGE_MAP
## Where the Deckbox's Close led when it was saved.
var back_from_deckbox: RunFlow.Screen = RunFlow.Screen.STAGE_MAP


## [param saved_run] as plain data, saved on [param screen], with the Deckbox's Close leading
## to [param back].
static func data_of(saved_run: Run, screen_saved: RunFlow.Screen, back: RunFlow.Screen) -> Dictionary:
	return {
		"format": FORMAT,
		"build": build(),
		"screen": RunFlow.Screen.keys()[screen_saved],
		"back_from_deckbox": RunFlow.Screen.keys()[back],
		"run": saved_run.to_data(),
	}


## The snapshot [param data] holds, which must be of this build's format (is_current()).
static func from_data(data: Dictionary) -> SavedRun:
	var made: SavedRun = SavedRun.new()
	made.run = Run.from_data(data["run"])
	made.screen = RunFlow.Screen.get(str(data.get("screen", "")), RunFlow.Screen.STAGE_MAP) as RunFlow.Screen
	made.back_from_deckbox = RunFlow.Screen.get(
		str(data.get("back_from_deckbox", "")), RunFlow.Screen.STAGE_MAP) as RunFlow.Screen
	return made


## Whether [param data] is a snapshot of this build's format, which can be loaded.
static func is_current(data: Dictionary) -> bool:
	return data.has("run") and typeof(data.get("format")) in [TYPE_INT, TYPE_FLOAT] and int(data["format"]) == FORMAT


## The version of the build that wrote [param data], or "" if it does not say.
static func build_of(data: Dictionary) -> String:
	return str(data.get("build", ""))


## This build's version, as the main menu shows it.
static func build() -> String:
	return str(ProjectSettings.get_setting(VERSION_SETTING, ""))


## Writes [param data] to [param path], whole or not at all: beside the file first, read back,
## since a full disk can leave it cut short without an error, and then put in its place. So a
## game that stops while saving, or cannot save, keeps the last save. Returns whether it was
## saved.
static func write(data: Dictionary, path: String) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if not _put_back(path):
		return false
	var writing: String = path + WRITING
	var text: String = JSON.stringify(data, "\t", false, true)
	var file: FileAccess = FileAccess.open(writing, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.close()
	if FileAccess.get_file_as_bytes(writing) != text.to_utf8_buffer():
		DirAccess.remove_absolute(writing)
		return false
	if _put_in_place(path):
		return true
	# With the last save gone, the one beside it is the only copy, which _put_back() puts back.
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(writing)
	return false


## The snapshot at [param path] as plain data, or an empty Dictionary when there is none or
## it cannot be read. One left whole beside its file, with none in its place, is put back
## first, and read where it is if it cannot be. It is not checked here: ask is_current()
## before loading it.
static func read(path: String) -> Dictionary:
	if path == "":
		return {}
	_put_back(path)
	var file: FileAccess = FileAccess.open(path if FileAccess.file_exists(path) else path + WRITING, FileAccess.READ)
	return _data_in(file.get_as_text()) if file != null else {}


## Whether there is a saved run for read() to give.
static func exists(path: String) -> bool:
	return not read(path).is_empty()


## Deletes the run saved at [param path], and any left beside its file, which would otherwise be
## put back. That one goes first, in case the game closes in between.
static func delete(path: String) -> void:
	if path == "":
		return
	for file: String in [path + WRITING, path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


## The Content a saved run or a Run Log names by [param path], loaded. A path saved while
## Card Definitions were .tres files names the Card Spec (.card) that replaced it (engine ADR
## 0130), so a run saved before loads as it was.
static func content_at(path: String) -> Resource:
	return load(current_path(path))


## [param path], a path a saved run or a Run Log names, as Content names it now: a Card
## Definition's .tres in content/cards/, potions/, emblems/ or tokens/ is now its .card
## (engine ADR 0130). Any other path is as it was.
static func current_path(path: String) -> String:
	if path.get_extension() == "tres" and CARD_SPEC_FOLDERS.any(func(folder: String) -> bool: return path.begins_with(folder)):
		return path.get_basename() + "." + CardSpecLoader.EXTENSION
	return path


## The path Content [param resource] is saved by. A resource made in code has none and
## cannot be saved.
static func path_of(resource: Resource) -> String:
	assert(resource.resource_path != "", "Only Content can be saved, and %s has no file." % resource)
	return resource.resource_path


## The paths of [param resources], in order.
static func paths_of(resources: Array) -> Array[String]:
	var found: Array[String] = []
	for resource: Resource in resources:
		found.append(path_of(resource))
	return found


## Puts back a snapshot that was written whole beside [param path] but never put in its place:
## on Windows, Godot removes the old file before it moves the new one in, and the move can fail.
## Returns whether a new one may be written: false while the only copy there is stays beside its
## file, whether it could not be moved or, held by another program, could not be read.
static func _put_back(path: String) -> bool:
	if FileAccess.file_exists(path) or not FileAccess.file_exists(path + WRITING):
		return true
	var file: FileAccess = FileAccess.open(path + WRITING, FileAccess.READ)
	if file == null:
		return false
	var is_whole: bool = not _data_in(file.get_as_text()).is_empty()
	file.close()
	return not is_whole or _put_in_place(path)


## Moves the snapshot written beside [param path] into its place. Returns whether it is there.
static func _put_in_place(path: String) -> bool:
	for attempt: int in RENAME_ATTEMPTS:
		if DirAccess.rename_absolute(path + WRITING, path) == OK:
			return true
		OS.delay_msec(RENAME_WAIT_MSEC)
	return false


## What a snapshot's [param text] holds, or an empty Dictionary when it is no JSON object, as one
## cut short is not.
static func _data_in(text: String) -> Dictionary:
	var json: JSON = JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return {}
	return json.data
