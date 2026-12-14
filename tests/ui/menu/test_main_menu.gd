extends GutTest
## The main menu leads to the start form, the card gallery and out of the game; the start
## form opens the Encounter Screen on the encounter it describes.

## Where the Patch tests keep a Patch's record, and the Release it is of.
const PATCH_ROOT: String = "user://test_main_menu_patch/"
const PATCH_BASE: String = "0.3.0"

var _went_to: Array[String] = []
var _has_quit: bool = false
## PatchLoader's state before the test, put back after it.
var _patch_state_was: Array[String] = []


func before_each() -> void:
	_went_to.clear()
	_has_quit = false
	EncounterScreen.request = null
	_patch_state_was = [PatchLoader.folder, PatchLoader.base_version, PatchLoader.patch_version]


func after_each() -> void:
	EncounterScreen.request = null
	PatchLoader.folder = _patch_state_was[0]
	PatchLoader.base_version = _patch_state_was[1]
	PatchLoader.patch_version = _patch_state_was[2]
	var folder: String = PatchLoader.folder_of(PATCH_ROOT, PATCH_BASE)
	for path: String in [folder + PatchLoader.RECORD, folder, PATCH_ROOT]:
		if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path):
			DirAccess.remove_absolute(path)


func test_quit_game_quits() -> void:
	var menu: MainMenu = _menu(PackedStringArray())

	menu.button("Quit Game").pressed.emit()

	assert_true(_has_quit)
	assert_eq(_went_to.size(), 0)


func test_the_scenes_are_the_menu_the_form_and_the_screen() -> void:
	assert_true(ResourceLoader.exists(MainMenu.ENCOUNTER))
	var menu: Node = (load("res://ui/menu/main_menu.tscn") as PackedScene).instantiate()
	var form: Node = (load(MainMenu.START_FORM) as PackedScene).instantiate()

	assert_true(menu is MainMenu)
	assert_true(form is StartForm)
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"), "res://ui/menu/main_menu.tscn")
	menu.free()
	form.free()


func test_effect_callouts_float_in_front_of_him_and_behind_the_wisp_on_whole_pixels_taking_no_clicks() -> void:
	var menu: MainMenu = _menu(PackedStringArray())
	menu.size = Vector2(1920, 1080)
	await wait_process_frames(2)
	var soldier: MenuSoldier = menu.soldier()
	soldier.set_process(false)

	soldier.advance(soldier.sequence().seconds_until_flash() + 0.5)

	var layer: MenuCallouts = menu.callouts()
	var shown: Array[EffectCallout] = layer.callouts().shown()
	assert_eq(shown.size(), 1, "his first effect's")
	assert_gt(layer.get_index(), soldier.get_parent().get_parent().get_index(), "drawn in front of him")
	assert_lt(layer.get_index(), menu.wisp().get_index(), "and behind the Wisp")
	assert_eq(layer.mouse_filter, Control.MOUSE_FILTER_IGNORE, "it takes no clicks")
	assert_eq(layer.callouts().square(), soldier.get_global_rect(), "it knows where he stands")
	var drawn: Rect2 = shown[0].drawn_rect(soldier.get_global_rect(), layer.callouts().age_of(shown[0]))
	assert_eq(drawn.position, drawn.position.round(), "on whole pixels")


func test_the_wisp_trails_sparks_in_its_color_just_behind_it_taking_no_clicks() -> void:
	var menu: MainMenu = _menu(PackedStringArray())
	menu.size = Vector2(1920, 1080)
	await wait_process_frames(2)
	var layer: MenuSparks = menu.sparks()
	layer.set_process(false)

	layer.advance(0.5)

	var sparks: Array[WispSparks.Spark] = layer.sparks().sparks().filter(
			func(spark: WispSparks.Spark) -> bool: return spark.age == 0.0)
	assert_gt(sparks.size(), 0, "left about the Wisp")
	for spark: WispSparks.Spark in sparks:
		assert_eq(spark.color, menu.wisp().flight().color(), "in its color")
		assert_eq(spark.position, menu.wisp().drawn_rect().get_center(), "in its middle")
	assert_gt(layer.get_index(), menu.callouts().get_index(), "in front of his callouts")
	assert_eq(layer.get_index(), menu.wisp().get_index() - 1, "just behind the Wisp")
	assert_eq(layer.mouse_filter, Control.MOUSE_FILTER_IGNORE, "it takes no clicks")


## Milestone 20's T3: a playtest build's main menu hides its developer entries; CH10
## (milestone 22): it offers New Run above Quit Game; and KS6 (milestone 29): Credits between.
func test_a_playtest_menu_offers_new_run_credits_and_quit_game() -> void:
	var menu: MainMenu = _menu(PackedStringArray(), true)

	for entry: String in MainMenu.DEVELOPER_ENTRIES:
		assert_null(menu.button(entry), "%s is hidden." % entry)
	assert_eq(_texts_of(menu), ["New Run", "Credits", "Quit Game"] as Array[String])
	menu.button("Quit Game").pressed.emit()
	assert_true(_has_quit)


## Game ADR 0132 (UP5): once the menu has opened and its first frame been drawn, and not
## before, a launch that loaded a Patch has reached it, and the note that it has yet to is
## cleared, so the Patch is not skipped at the next launch.
func test_the_menu_clears_the_patch_note_once_it_has_opened_and_drawn() -> void:
	await _note_patch_starting()

	_menu(PackedStringArray())
	var at_ready: bool = _is_patch_starting()
	await get_tree().process_frame
	var after_one_frame: bool = _is_patch_starting()
	for frame: int in 2:
		await get_tree().process_frame
	var after_three_frames: bool = _is_patch_starting()

	assert_true(at_ready)
	assert_true(after_one_frame)
	assert_false(after_three_frames)


## Game ADR 0132 (UP5): a launch that goes on where the command line asked reached the menu
## too, though the menu is gone by the time the note is cleared.
func test_a_menu_that_goes_on_where_the_command_line_asked_clears_the_patch_note() -> void:
	await _note_patch_starting()

	var menu: MainMenu = _menu(PackedStringArray([CreditsScreen.FLAG]))
	menu.free()
	for frame: int in 3:
		await get_tree().process_frame

	assert_eq(_went_to, [Screens.CREDITS] as Array[String])
	assert_false(_is_patch_starting())


## A launch that loaded a Patch, and the note in its record that it has yet to reach the
## main menu. First lets the menus of tests before it clear what they would, so that none
## clears this note.
func _note_patch_starting() -> void:
	for frame: int in 3:
		await get_tree().process_frame
	var folder: String = PatchLoader.folder_of(PATCH_ROOT, PATCH_BASE)
	DirAccess.make_dir_recursive_absolute(folder)
	var file: FileAccess = FileAccess.open(folder + PatchLoader.RECORD, FileAccess.WRITE)
	file.store_string(JSON.stringify({"base": PATCH_BASE, "version": "0.3.1", "starting": true, "pid": 4242, "failed": []}))
	file.close()
	PatchLoader.folder = PATCH_ROOT
	PatchLoader.base_version = PATCH_BASE
	PatchLoader.patch_version = "0.3.1"


func _is_patch_starting() -> bool:
	return PatchLoader.record_in(PatchLoader.folder_of(PATCH_ROOT, PATCH_BASE))["starting"]


func _menu(arguments: PackedStringArray, is_playtest: bool = false) -> MainMenu:
	var menu: MainMenu = MainMenu.new()
	menu.navigate = _go
	menu.quit = func() -> void: _has_quit = true
	menu.arguments = arguments
	menu.is_playtest = is_playtest
	add_child_autofree(menu)
	return menu


## The menu's buttons' words, top to bottom.
func _texts_of(menu: MainMenu) -> Array[String]:
	var texts: Array[String] = []
	for found: Node in menu.window().find_children("*", "Button", true, false):
		texts.append((found as Button).text)
	return texts


func _go(scene: String) -> void:
	_went_to.append(scene)
