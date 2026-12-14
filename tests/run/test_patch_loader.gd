extends GutTest
## Updates without a new download (game ADR 0132): an exported playtest build loads the
## installed Patch of its own Release over its executable's pack, plays the Patch's version,
## and skips a Patch that broke a start. The pack is never really loaded here: a test hands
## PatchLoader a stand-in for ProjectSettings.load_resource_pack().

const ROOT: String = "user://test_patch_loader/"
const RELEASE: String = "0.3.0"
const PATCH_VERSION: String = "0.3.1"
const NOT_RUNNING: int = 4242
const RUNNING: int = 4343
## A process id no process has: Linux gives none above 2^22.
const NO_PROCESS: int = 4194305

## The packs the stand-in was asked to load, by path.
var _loaded: Array[String] = []
## What the stand-in answers.
var _loads: bool = true
## The loaders the stand-in for registering was handed, by path.
var _registered: Array[String] = []
## What PatchLoader and the version setting held before the test, put back after it.
var _folder_was: String = ""
var _base_was: String = ""
var _patch_was: String = ""
var _version_was: Variant = null  # A project setting: any type.


func before_each() -> void:
	DirAccess.make_dir_recursive_absolute(_folder())
	_loaded = []
	_loads = true
	_registered = []
	_folder_was = PatchLoader.folder
	_base_was = PatchLoader.base_version
	_patch_was = PatchLoader.patch_version
	_version_was = ProjectSettings.get_setting(PatchLoader.VERSION_SETTING)


func after_each() -> void:
	PatchLoader.folder = _folder_was
	PatchLoader.base_version = _base_was
	PatchLoader.patch_version = _patch_was
	ProjectSettings.set_setting(PatchLoader.VERSION_SETTING, _version_was)
	_remove_tree(ROOT)


## UP7: only an exported playtest build loads a Patch. The editor, the tests and a developer
## build lack one feature or the other.
func test_only_an_exported_playtest_build_loads_patches() -> void:
	assert_true(PatchLoader.may_load_patches(_features(["template", "template_release", "playtest"])))
	assert_false(PatchLoader.may_load_patches(_features(["template", "template_release"])), "A developer export.")
	assert_false(PatchLoader.may_load_patches(_features(["editor", "playtest"])), "The editor.")
	assert_false(PatchLoader.may_load_patches(_features([])))


## UP4, UP6: as it starts, an exported playtest build loads its Release's Patch, registers the
## resource loader the Patch adds, and plays the Patch's version, which a saved run reads,
## while the Release is kept as the Base Version.
func test_an_exported_playtest_build_loads_its_patch_and_plays_its_version() -> void:
	_install({"base": RELEASE, "version": PATCH_VERSION, "starting": false, "failed": []})
	ProjectSettings.set_setting(PatchLoader.VERSION_SETTING, RELEASE)
	PatchLoader.folder = ROOT

	PatchLoader.load_patch(_features(["template", "playtest"]), _load_pack, _class_list, _register)

	assert_eq(_loaded, [_folder() + PatchLoader.PACK] as Array[String])
	assert_eq(_registered, ["res://spike_loader.gd"] as Array[String])
	assert_eq(PatchLoader.patch_version, PATCH_VERSION)
	assert_eq(SavedRun.build(), PATCH_VERSION)
	assert_eq(PatchLoader.base_version, RELEASE)


## UP7: any other build loads nothing, registers nothing and plays its own version.
func test_any_other_build_loads_no_patch() -> void:
	_install({"base": RELEASE, "version": PATCH_VERSION, "starting": false, "failed": []})
	ProjectSettings.set_setting(PatchLoader.VERSION_SETTING, RELEASE)
	PatchLoader.folder = ROOT

	PatchLoader.load_patch(_features(["template"]), _load_pack, _class_list, _register)

	assert_eq(_loaded, [] as Array[String])
	assert_eq(_registered, [] as Array[String])
	assert_eq(PatchLoader.patch_version, "")
	assert_eq(SavedRun.build(), RELEASE)
	assert_eq(PatchLoader.base_version, RELEASE)


## UP4: each Release keeps its Patch in a folder of its own, so a Release unzipped beside
## another, sharing the user directory, never loads or deletes the other's Patch.
func test_a_release_leaves_another_releases_patch_alone() -> void:
	var older: String = PatchLoader.folder_of(ROOT, "0.2.0")
	DirAccess.make_dir_recursive_absolute(older)
	_write(older + PatchLoader.RECORD, JSON.stringify({"base": "0.2.0", "version": "0.2.4", "starting": false, "failed": []}))
	_write(older + PatchLoader.PACK, "pack")
	ProjectSettings.set_setting(PatchLoader.VERSION_SETTING, RELEASE)
	PatchLoader.folder = ROOT

	PatchLoader.load_patch(_features(["template", "playtest"]), _load_pack, _class_list, _register)

	assert_eq(_loaded, [] as Array[String])
	assert_true(FileAccess.file_exists(older + PatchLoader.PACK))
	assert_true(FileAccess.file_exists(older + PatchLoader.RECORD))


## UP4: the installed Patch of this executable's Release is loaded, and its version is the
## one played.
func test_a_patch_of_this_release_is_loaded() -> void:
	_install({"base": RELEASE, "version": PATCH_VERSION, "starting": false, "failed": []})

	var played: String = _start()

	assert_eq(played, PATCH_VERSION)
	assert_eq(_loaded, [_folder() + PatchLoader.PACK] as Array[String])


## UP4: a record in this Release's folder that names another Release is not this Release's,
## so it is deleted with its Patch and nothing is loaded.
func test_a_record_naming_another_release_is_deleted_with_its_patch() -> void:
	_install({"base": "0.2.0", "version": "0.2.4", "starting": false, "failed": []})

	var played: String = _start()

	assert_eq(played, "")
	assert_eq(_loaded, [] as Array[String])
	assert_eq(DirAccess.get_files_at(_folder()).size(), 0)


## UP4: with no Patch installed nothing is loaded and nothing is written.
func test_with_no_patch_nothing_is_loaded() -> void:
	var played: String = _start()

	assert_eq(played, "")
	assert_eq(_loaded, [] as Array[String])
	assert_eq(DirAccess.get_files_at(_folder()).size(), 0)


## UP4: a record that can't be read says nothing of its Patch, so both are deleted, and so is
## a record left half written.
func test_an_unreadable_record_is_deleted_with_its_patch() -> void:
	_write(_folder() + PatchLoader.RECORD, "{ not json")
	_write(_folder() + PatchLoader.RECORD + ".writing", "{")
	_write(_folder() + PatchLoader.PACK, "pack")

	var played: String = _start()

	assert_eq(played, "")
	assert_eq(_loaded, [] as Array[String])
	assert_eq(DirAccess.get_files_at(_folder()).size(), 0)


## UP4: a record of the wrong shape says nothing of its Patch either.
func test_a_record_of_the_wrong_shape_is_deleted_with_its_patch() -> void:
	_install({"base": RELEASE, "version": PATCH_VERSION, "starting": "no", "failed": []})

	var played: String = _start()

	assert_eq(played, "")
	assert_eq(DirAccess.get_files_at(_folder()).size(), 0)


## UP4: a record written whole beside its file but never put in its place, as on Windows when
## the move fails after the old record is removed, is put back and its Patch loaded.
func test_a_record_left_beside_its_file_is_put_back() -> void:
	_install({"base": RELEASE, "version": PATCH_VERSION, "starting": false, "failed": ["0.3.0-rc"]})
	DirAccess.rename_absolute(_folder() + PatchLoader.RECORD, _folder() + PatchLoader.RECORD + ".writing")

	var played: String = _start()

	assert_eq(played, PATCH_VERSION)
	assert_eq(PatchLoader.failed_versions(_folder()), PackedStringArray(["0.3.0-rc"]))
	assert_false(FileAccess.file_exists(_folder() + PatchLoader.RECORD + ".writing"))


## UP4: a record whose Patch is gone, as one that broke a start is, loads nothing and is kept,
## since it remembers the versions that broke a start.
func test_a_record_without_its_patch_loads_nothing() -> void:
	_install({"base": RELEASE, "version": PATCH_VERSION, "starting": false, "failed": ["0.3.0-rc"]})
	DirAccess.remove_absolute(_folder() + PatchLoader.PACK)

	var played: String = _start()

	assert_eq(played, "")
	assert_eq(_loaded, [] as Array[String])
	assert_eq(PatchLoader.failed_versions(_folder()), PackedStringArray(["0.3.0-rc"]))


## UP5: a Patch is marked as starting until the main menu opens, and once it has the next
## launch loads it again.
func test_a_patch_is_marked_starting_until_the_main_menu_opens() -> void:
	_install({"base": RELEASE, "version": PATCH_VERSION, "starting": false, "failed": []})

	_start()
	var note: Dictionary = PatchLoader.record_in(_folder())
	PatchLoader.clear_starting(_folder())
	var cleared: Dictionary = PatchLoader.record_in(_folder())
	var played_next: String = _start(NOT_RUNNING)

	assert_true(note["starting"])
	assert_eq(int(note["pid"]), OS.get_process_id())
	assert_almost_eq(float(note["since"]), Time.get_unix_time_from_system(), 5.0)
	assert_false(cleared["starting"])
	assert_false(cleared.has("pid"))
	assert_eq(played_next, PATCH_VERSION)
	assert_eq(_loaded.size(), 2)


## UP5: one start that never reached the main menu, its process gone, may be the player
## closing the window as it loaded, so the Patch is loaded again, with a strike against it.
func test_a_patch_whose_last_start_never_reached_the_main_menu_is_tried_again() -> void:
	_install({"base": RELEASE, "version": PATCH_VERSION, "starting": true, "pid": NOT_RUNNING,
		"since": Time.get_unix_time_from_system(), "failed": []})

	var played: String = _start()
	var note: Dictionary = PatchLoader.record_in(_folder())

	assert_eq(played, PATCH_VERSION)
	assert_eq(_loaded, [_folder() + PatchLoader.PACK] as Array[String])
	assert_true(note["starting"])
	assert_eq(int(note["strikes"]), 1)
	assert_eq(int(note["pid"]), OS.get_process_id())
	assert_eq(PatchLoader.failed_versions(_folder()), PackedStringArray([]))


## UP5: a start that reaches the main menu forgives the one before it that never did.
func test_reaching_the_main_menu_forgives_a_start_that_never_did() -> void:
	_install({"base": RELEASE, "version": PATCH_VERSION, "starting": true, "pid": NOT_RUNNING,
		"since": Time.get_unix_time_from_system(), "strikes": 1, "failed": []})
	PatchLoader.clear_starting(_folder())
	_write(_folder() + PatchLoader.RECORD, JSON.stringify(PatchLoader.record_in(_folder()).merged(
		{"starting": true, "pid": NOT_RUNNING, "since": Time.get_unix_time_from_system()}, true)))

	var played: String = _start()

	assert_eq(played, PATCH_VERSION)
	assert_eq(int(PatchLoader.record_in(_folder())["strikes"]), 1)


## UP5: a Patch whose last two starts in a row never reached the main menu, its process gone,
## is skipped however recent the note: it is deleted, its version is recorded once as one
## that broke a start, and the Release is played.
func test_a_patch_whose_last_two_starts_never_reached_the_main_menu_is_skipped() -> void:
	_install({"base": RELEASE, "version": PATCH_VERSION, "starting": true, "pid": NOT_RUNNING,
		"since": Time.get_unix_time_from_system(), "strikes": 1, "failed": ["0.3.0-rc"]})

	var played: String = _start()

	assert_eq(played, "")
	assert_eq(_loaded, [] as Array[String])
	assert_false(FileAccess.file_exists(_folder() + PatchLoader.PACK))
	assert_false(PatchLoader.record_in(_folder())["starting"])
	assert_false(PatchLoader.record_in(_folder()).has("strikes"))
	assert_eq(PatchLoader.failed_versions(_folder()), PackedStringArray(["0.3.0-rc", PATCH_VERSION]))


## UP5: a second launch while the first is still starting, its process still running, loads
## the Patch without blaming it.
func test_a_second_launch_while_the_first_is_starting_loads_the_patch() -> void:
	_install({"base": RELEASE, "version": PATCH_VERSION, "starting": true, "pid": RUNNING,
		"since": Time.get_unix_time_from_system(), "failed": []})

	var played: String = _start()

	assert_eq(played, PATCH_VERSION)
	assert_eq(_loaded, [_folder() + PatchLoader.PACK] as Array[String])
	assert_true(FileAccess.file_exists(_folder() + PatchLoader.PACK))
	assert_eq(PatchLoader.failed_versions(_folder()), PackedStringArray([]))


## UP5: a note left by a launch long ago means that launch never reached the main menu, even
## while a process of its id is running, since an id is used again after a restart.
func test_an_old_note_counts_against_the_patch_even_while_a_process_of_its_id_runs() -> void:
	_install({"base": RELEASE, "version": PATCH_VERSION, "starting": true, "pid": RUNNING,
		"since": Time.get_unix_time_from_system() - PatchLoader.START_SECONDS - 1.0, "strikes": 1, "failed": []})

	var played: String = _start()

	assert_eq(played, "")
	assert_false(FileAccess.file_exists(_folder() + PatchLoader.PACK))
	assert_eq(PatchLoader.failed_versions(_folder()), PackedStringArray([PATCH_VERSION]))


## UP5: a note dated ahead of the clock, which was put back since, never ended either.
func test_a_note_dated_ahead_of_the_clock_counts_against_the_patch() -> void:
	_install({"base": RELEASE, "version": PATCH_VERSION, "starting": true, "pid": RUNNING,
		"since": Time.get_unix_time_from_system() + 3600.0, "strikes": 1, "failed": []})

	var played: String = _start()

	assert_eq(played, "")
	assert_eq(PatchLoader.failed_versions(_folder()), PackedStringArray([PATCH_VERSION]))


## UP5: whether the launch that left a note still runs is read from /proc where there is one,
## since Godot knows only its own child processes; elsewhere it may be.
func test_a_launch_is_known_running_by_its_process() -> void:
	assert_true(PatchLoader.may_be_running(OS.get_process_id()))
	if not DirAccess.dir_exists_absolute("/proc/self"):
		pass_test("No /proc here: any process may be running.")
		return
	assert_false(PatchLoader.may_be_running(0))
	assert_false(PatchLoader.may_be_running(NO_PROCESS))


## UP5: as it starts, an exported playtest build counts against a Patch a launch that is
## gone, its note however recent.
func test_an_exported_playtest_build_counts_a_launch_that_is_gone_against_its_patch() -> void:
	if not DirAccess.dir_exists_absolute("/proc/self"):
		pass_test("No /proc here: only the note's age can tell.")
		return
	_install({"base": RELEASE, "version": PATCH_VERSION, "starting": true, "pid": NO_PROCESS,
		"since": Time.get_unix_time_from_system(), "strikes": 1, "failed": []})
	ProjectSettings.set_setting(PatchLoader.VERSION_SETTING, RELEASE)
	PatchLoader.folder = ROOT

	PatchLoader.load_patch(_features(["template", "playtest"]), _load_pack, _class_list, _register)

	assert_eq(_loaded, [] as Array[String])
	assert_eq(PatchLoader.patch_version, "")
	assert_eq(PatchLoader.failed_versions(_folder()), PackedStringArray([PATCH_VERSION]))


## UP5: a version that broke a start is never loaded again, even when its pack could not be
## deleted, and is recorded only once.
func test_a_version_that_broke_a_start_is_never_loaded_again() -> void:
	_install({"base": RELEASE, "version": PATCH_VERSION, "starting": false, "failed": [PATCH_VERSION]})

	var played: String = _start()

	assert_eq(played, "")
	assert_eq(_loaded, [] as Array[String])
	assert_false(FileAccess.file_exists(_folder() + PatchLoader.PACK))
	assert_eq(PatchLoader.failed_versions(_folder()), PackedStringArray([PATCH_VERSION]))


## UP5: a Patch Godot can't load is skipped as one that broke a start.
func test_a_patch_that_fails_to_load_is_skipped() -> void:
	_install({"base": RELEASE, "version": PATCH_VERSION, "starting": false, "failed": []})
	_loads = false

	var played: String = _start()

	assert_eq(played, "")
	assert_false(FileAccess.file_exists(_folder() + PatchLoader.PACK))
	assert_eq(PatchLoader.failed_versions(_folder()), PackedStringArray([PATCH_VERSION]))


## UP5: without the starting note a Patch that broke the start would break every start, so a
## note that can't be written loads nothing; the Patch is kept for the next launch.
func test_a_patch_is_not_loaded_when_its_note_cannot_be_written() -> void:
	_install({"base": RELEASE, "version": PATCH_VERSION, "starting": false, "failed": []})
	DirAccess.make_dir_recursive_absolute(_folder() + PatchLoader.RECORD + ".writing")

	var played: String = _start()

	assert_eq(played, "")
	assert_eq(_loaded, [] as Array[String])
	assert_true(FileAccess.file_exists(_folder() + PatchLoader.PACK))
	assert_eq(PatchLoader.failed_versions(_folder()), PackedStringArray([]))


## UP5: the main menu's arrival clears the note only for a launch that loaded a Patch, so a
## developer build sharing the user directory never clears an exported build's note.
func test_reaching_the_main_menu_clears_the_note_only_when_a_patch_was_loaded() -> void:
	_install({"base": RELEASE, "version": PATCH_VERSION, "starting": true, "pid": NOT_RUNNING, "failed": []})
	PatchLoader.folder = ROOT
	PatchLoader.base_version = RELEASE

	PatchLoader.patch_version = ""
	PatchLoader.reached_main_menu()
	var without_patch: bool = PatchLoader.record_in(_folder())["starting"]
	PatchLoader.patch_version = PATCH_VERSION
	PatchLoader.reached_main_menu()
	var with_patch: bool = PatchLoader.record_in(_folder())["starting"]

	assert_true(without_patch)
	assert_false(with_patch)


## UP4: a resource loader new in the Patch is found to be registered, as Godot registers those
## the executable's pack names before any Patch is loaded. A loader extending another counts;
## one already known, a saver and a class that is not a loader do not.
func test_a_resource_loader_new_in_the_patch_is_found_for_registering() -> void:
	var before: Array[Dictionary] = [
		_class("CardSpecLoader", "ResourceFormatLoader", "res://card_spec_loader.gd"),
		_class("MmEffect", "Resource", "res://mm_effect.gd"),
	]
	var after: Array[Dictionary] = before.duplicate()
	after.append_array([
		_class("SpikeLoader", "ResourceFormatLoader", "res://spike_loader.gd"),
		_class("FancySpikeLoader", "SpikeLoader", "res://fancy_spike_loader.gd"),
		_class("SpikeSaver", "ResourceFormatSaver", "res://spike_saver.gd"),
		_class("SpikeEffect", "MmEffect", "res://spike_effect.gd"),
	])

	var found: PackedStringArray = PatchLoader.new_loader_paths(before, after)

	assert_eq(found, PackedStringArray(["res://spike_loader.gd", "res://fancy_spike_loader.gd"]))


## UP10: PatchLoader is the first autoload, so Godot runs it before any other autoload and the
## main scene. It is not a singleton: its class_name could not match a singleton's name.
func test_the_patch_loader_is_the_first_autoload() -> void:
	var autoloads: Array[String] = []
	for property: Dictionary in ProjectSettings.get_property_list():
		if str(property["name"]).begins_with("autoload/"):
			autoloads.append(property["name"])

	assert_gt(autoloads.size(), 0)
	assert_eq(autoloads[0], "autoload/PatchLoader")
	assert_eq(ProjectSettings.get_setting("autoload/PatchLoader"), "res://run/patch_loader.gd")


## UP10: nothing Godot loads before the Patch names another class of the game or loads a
## file as it is registered: the resource loaders and savers a class_name registers, and
## PatchLoader. Godot keeps whatever they load then, from the executable's own pack, for the
## whole session, so a Patch could never change it and the Patch's code would run against
## the Release's. They may name each other, since they are loaded as early. A loader or saver
## loads what it needs by path inside a method, when it is first used. Whatever runs as Godot
## registers it is ruled out whole, however it is written: a member variable given a value
## where it is declared, an inner class, an _init() or a _static_init(); and so are
## preloading, extending a path, and a load outside a method.
func test_nothing_loaded_before_the_patch_names_another_class_of_the_game() -> void:
	var classes: Dictionary[String, String] = {}
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		classes[str(entry["class"])] = str(entry["base"])
	var early: Dictionary[String, String] = {"PatchLoader": "res://run/patch_loader.gd"}
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		if _extends_any(str(entry["class"]), classes, ["ResourceFormatLoader", "ResourceFormatSaver"]):
			early[str(entry["class"])] = str(entry["path"])

	var named: Array[String] = []
	for early_class: String in early:
		var code: String = _code_of(FileAccess.get_file_as_string(early[early_class]))
		for word: String in _words_of(code):
			if classes.has(word) and not early.has(word):
				named.append("%s names %s" % [early_class, word])
		if RegEx.create_from_string("\\bpreload\\s*\\(").search(code) != null:
			named.append("%s preloads a file" % early_class)
		if RegEx.create_from_string("\\bextends\\s*\"").search(code) != null:
			named.append("%s extends a path" % early_class)
		if early_class == "PatchLoader":
			continue
		if RegEx.create_from_string("\\bfunc\\s+_(static_)?init\\b").search(code) != null:
			named.append("%s runs code as it is registered" % early_class)
		if RegEx.create_from_string("(?m)^(@\\S+\\s+)*(static\\s+)?var\\b[^\\n]*=").search(code) != null:
			named.append("%s gives a member a value as it is registered" % early_class)
		if RegEx.create_from_string("(?m)^\\s*class\\s").search(code) != null:
			named.append("%s has an inner class" % early_class)
		if RegEx.create_from_string("(?m)^\\S[^\\n]*\\bload\\s*\\(").search(code) != null:
			named.append("%s loads a file outside a method" % early_class)

	assert_gt(early.size(), 2, "The Card Spec loader and saver are among them.")
	assert_eq(named, [] as Array[String])


func _start(is_running_id: int = RUNNING) -> String:
	return PatchLoader.start(_folder(), RELEASE, _load_pack, func(pid: int) -> bool: return pid == is_running_id)


func _load_pack(path: String) -> bool:
	_loaded.append(path)
	return _loads


func _register(path: String) -> void:
	_registered.append(path)


## The global class list as Godot gives it, with a resource loader new in the Patch once the
## Patch is loaded.
func _class_list() -> Array[Dictionary]:
	var classes: Array[Dictionary] = [_class("CardSpecLoader", "ResourceFormatLoader", "res://card_spec_loader.gd")]
	if not _loaded.is_empty():
		classes.append(_class("SpikeLoader", "ResourceFormatLoader", "res://spike_loader.gd"))
	return classes


## The folder this Release keeps its Patch in, under the test's own.
func _folder() -> String:
	return PatchLoader.folder_of(ROOT, RELEASE)


## A Patch installed in this Release's folder: its record and a pack standing in for it.
func _install(record: Dictionary) -> void:
	_write(_folder() + PatchLoader.RECORD, JSON.stringify(record))
	_write(_folder() + PatchLoader.PACK, "pack")


func _write(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _remove_tree(path: String) -> void:
	for directory: String in DirAccess.get_directories_at(path):
		_remove_tree(path + directory + "/")
	for file: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path + file)
	DirAccess.remove_absolute(path)


## OS.has_feature() as a build with exactly [param features] would answer it.
func _features(features: Array[String]) -> Callable:
	return func(feature: String) -> bool: return feature in features


## Whether [param class_title] extends one of [param natives], directly or through classes of
## [param bases], a global class list as class to base.
func _extends_any(class_title: String, bases: Dictionary[String, String], natives: Array[String]) -> bool:
	var current: String = class_title
	while bases.has(current):
		current = bases[current]
	return current in natives


## [param source] without its comments and the text of its strings, which may name classes
## or hold a "#" without being code.
func _code_of(source: String) -> String:
	var strings: RegEx = RegEx.create_from_string("\"(?:[^\"\\\\\\n]|\\\\.)*\"|'(?:[^'\\\\\\n]|\\\\.)*'")
	var comments: RegEx = RegEx.create_from_string("#[^\\n]*")
	return comments.sub(strings.sub(source, "\"\"", true), "", true)


## The distinct words of [param code] that could name a class.
func _words_of(code: String) -> Array[String]:
	var found: Array[String] = []
	for match_found: RegExMatch in RegEx.create_from_string("\\b[A-Z][A-Za-z0-9_]*\\b").search_all(code):
		if not found.has(match_found.get_string()):
			found.append(match_found.get_string())
	return found


## An entry of ProjectSettings.get_global_class_list().
func _class(class_title: String, base: String, path: String) -> Dictionary:
	return {"class": StringName(class_title), "base": StringName(base), "path": path, "language": &"GDScript", "icon": ""}
