extends GutTest
## The main menu leads to the start form, the card gallery and out of the game; the start
## form opens the Encounter Screen on the encounter it describes.

var _went_to: Array[String] = []
var _has_quit: bool = false


func before_each() -> void:
	_went_to.clear()
	_has_quit = false
	EncounterScreen.request = null


func after_each() -> void:
	EncounterScreen.request = null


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
