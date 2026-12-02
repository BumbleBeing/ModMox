extends GutTest
## Choose your Hero (milestone 22, signed off from prototypes/choose_your_hero): the demo's
## six Named Heroes stepped through by the rim's arrows and the left and right keys, each
## shown with its name, Portrait and pips, the three Armor Slots, and its Emblems and Starting
## Items; Back returns to the main menu, Esc opens the Pause Menu (milestone 28), and Begin Run
## and Enter begin the run.

const SCREEN: Vector2 = Vector2(1920, 1080)
const FOLDER: String = "user://test_choose_hero/"
const SAVE: String = FOLDER + "run.json"
const LOGS: String = FOLDER + "logs/"
const ORDER: Array[String] = ["Elspeth", "Jace", "Liliana", "Koth", "Nissa", "Urza"]

var _screen: ChooseHeroScreen
var _went_to: Array[String] = []


func before_each() -> void:
	_went_to = []
	RunFlow.clear()
	DirAccess.make_dir_recursive_absolute(LOGS)
	RunFlow.use_storage(SAVE, LOGS)


func after_each() -> void:
	_take_the_cursor_away()
	RunFlow.clear()
	RunFlow.use_storage("", "")
	ChooseHeroScreen.has_left = false
	for folder: String in [LOGS, FOLDER]:
		for file: String in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder + file)
		DirAccess.remove_absolute(folder)
	await wait_process_frames(2)


## CH1: the screen opens on Elspeth: her Portrait, "Elspeth" in the rim's cut-out, and only
## the white pip lit.
func test_the_screen_opens_on_elspeth() -> void:
	await _open()

	assert_eq(_screen.hero().name, "Elspeth")
	assert_eq(_screen.shown_name(), "Elspeth")
	assert_eq(_screen.shown_portrait(), ContentHeroes.named("elspeth").portrait)
	assert_eq(_screen.lit_pips(), ["w"] as Array[String])


## CH2: the right arrow steps Elspeth, Jace, Liliana, Koth, Nissa, Urza and back to Elspeth,
## each click through the real pipeline, and the left arrow the other way.
func test_the_arrows_step_through_the_heroes_and_wrap() -> void:
	await _open()
	var seen: Array[String] = [_screen.shown_name()]

	for step: int in 6:
		await _click(_screen.arrow(false))
		seen.append(_screen.shown_name())
	assert_eq(seen, ORDER + ["Elspeth"] as Array[String])

	await _click(_screen.arrow(true))
	assert_eq(_screen.shown_name(), "Urza")


## CH2: the right and left keys step as the arrows do, and show their arrow held a moment.
func test_the_left_and_right_keys_step_through_the_heroes() -> void:
	await _open()

	await _press(KEY_RIGHT)
	assert_eq(_screen.shown_name(), "Jace")
	assert_true(_screen.arrow(false).is_held(), "The right arrow shows the step.")
	assert_false(_screen.arrow(true).is_held())
	await _press(KEY_LEFT)
	await _press(KEY_LEFT)

	assert_eq(_screen.shown_name(), "Urza")


## An arrow's button lightens under the cursor, through the real pipeline.
func test_an_arrow_answers_the_cursor() -> void:
	await _open()
	var right: HeroRimArrow = _screen.arrow(false)
	assert_false(right.is_hovered())

	await _move_to(right.get_global_rect().get_center())

	assert_true(right.is_hovered())
	assert_false(_screen.arrow(true).is_hovered())


## CH1 and CH3: each Hero lights its own Hero Color's pip, and Urza all five.
func test_each_hero_lights_its_own_pip_and_urza_all_five() -> void:
	await _open()
	var lit: Dictionary[String, Array] = {}

	for step: int in 6:
		lit[_screen.shown_name()] = _screen.lit_pips()
		_screen.step(1)

	assert_eq(lit, {
		"Elspeth": ["w"], "Jace": ["u"], "Liliana": ["b"], "Koth": ["r"], "Nissa": ["g"],
		"Urza": ["w", "u", "b", "r", "g"],
	} as Dictionary[String, Array])


## Each Hero shows its own Portrait, breathing at its own Breath Rate.
func test_each_hero_shows_its_own_portrait() -> void:
	await _open()

	for hero: NamedHero in ContentHeroes.all():
		assert_eq(_screen.shown_portrait(), hero.portrait, hero.name)
		_screen.step(1)


## CH4: every Hero shows the three Armor Slots, empty and with no X, and "None" under
## Emblems and under Starting Items.
func test_every_hero_shows_three_empty_armor_slots_and_none_in_each_list() -> void:
	await _open()

	for step: int in 6:
		assert_eq(_screen.armor_slot_outlines(), [
			SatchelLook.slot_outline(Armor.Slot.HELM), SatchelLook.slot_outline(Armor.Slot.CUIRASS),
			SatchelLook.slot_outline(Armor.Slot.GREAVES),
		] as Array[Texture2D], _screen.shown_name())
		assert_eq(_screen.emblem_texts(), ["None"] as Array[String], _screen.shown_name())
		assert_eq(_screen.starting_item_texts(), ["None"] as Array[String], _screen.shown_name())
		_screen.step(1)


## CH5: a Hero with three Emblems and three Starting Items lists all six, each with its
## picture and name, each list within its half of the rim's height, with no scrollbar.
func test_three_emblems_and_three_starting_items_fit_with_no_scrollbar() -> void:
	await _open()
	var look: HeroLook = HeroLook.of(ContentHeroes.named("koth"))
	for emblem: String in ["Cindercast Helm", "Gravewatch Helm", "Lionsguard Helm"]:
		look.emblems.append(HeroLook.Entry.new(emblem, load("res://ui/sprites/armor/%s.png" % emblem.to_snake_case()) as Texture2D))
	for potion: String in ["big_gulp", "fogbrew", "big_gulp"]:
		look.starting_items.append(HeroLook.Entry.new(potion.capitalize(), load("res://ui/sprites/potions/%s.png" % potion) as Texture2D))

	_screen.show_look(look)
	await wait_process_frames(2)

	assert_eq(_screen.emblem_texts(), ["Cindercast Helm", "Gravewatch Helm", "Lionsguard Helm"] as Array[String])
	assert_eq(_screen.starting_item_texts(), ["Big Gulp", "Fogbrew", "Big Gulp"] as Array[String])
	for list: Control in [_screen.emblem_list(), _screen.starting_item_list()]:
		for row: Control in list.get_children():
			assert_true(_has_picture(row), "Each entry has its picture.")
		var half: Rect2 = (list.get_parent() as Control).get_global_rect()
		assert_true(half.encloses(list.get_global_rect()), "The list stays within its half.")
	assert_eq(_screen.find_children("*", "ScrollContainer", true, false).size(), 0)


## CH6: Back returns to the main menu, and a saved run is still there to Continue.
func test_back_returns_to_the_main_menu_and_keeps_the_saved_run() -> void:
	var saved: Dictionary = _save_a_run()
	await _open()

	_screen.back_button().pressed.emit()

	assert_eq(_went_to, [Screens.MENU] as Array[String])
	assert_eq(SavedRun.read(SAVE), saved)
	assert_true(ChooseHeroScreen.has_left)


## CH6, as milestone 28 has it: Esc opens the Pause Menu, as on every screen but the main
## menu, and leaves the screen where it is.
func test_esc_opens_the_pause_menu() -> void:
	await _open()

	await _press(KEY_ESCAPE)

	assert_true(_screen.run_pause.is_open())
	assert_eq(_went_to, [] as Array[String])


## CH8: Begin Run deletes the old save and begins a run with the Hero shown: its name, its
## Portrait and its Hero Color, 90 cards dealt for it from the rolled Run Seed. The Stage
## Intro opens, where the new run is saved, and its Run Log's run_started line names the Hero.
func test_begin_run_begins_a_run_with_the_hero_shown() -> void:
	_save_a_run()
	await _open()
	_screen.roll_seed = func() -> int: return 77
	_screen.step(3)

	_screen.begin_button().pressed.emit()

	assert_eq(_went_to, [Screens.STAGE_INTRO] as Array[String])
	var run: Run = RunFlow.run
	assert_eq(run.hero, ContentHeroes.named("koth"))
	assert_eq(run.hero_name(), "Koth")
	assert_eq(run.run_seed, 77)
	assert_eq(run.collection.cards().size(), 90)
	var saved: SavedRun = SavedRun.from_data(SavedRun.read(SAVE))
	assert_eq(saved.run.run_seed, 77, "The old run's save is gone, and the new run's is there.")
	assert_eq(saved.screen, RunFlow.Screen.STAGE_INTRO)
	assert_eq(run.run_log.lines()[1]["hero"], ContentHeroes.named("koth").resource_path)


## CH8: Enter begins the run as Begin Run does.
func test_enter_begins_the_run() -> void:
	await _open()
	_screen.step(-1)

	await _press(KEY_ENTER)

	assert_eq(_went_to, [Screens.STAGE_INTRO] as Array[String])
	assert_eq(RunFlow.run.hero, ContentHeroes.urza())


## The screen says the words agreed in its design round.
func test_the_screen_says_its_words() -> void:
	await _open()

	assert_eq(_screen.title_text(), "Choose your Hero")
	assert_eq(_screen.heading_texts(), ["Emblems", "Starting Items"] as Array[String])
	assert_eq(_screen.back_button().text, "Back")
	assert_eq(_screen.begin_button().text, "Begin Run")


func _open() -> void:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(SCREEN)
	viewport.gui_disable_input = false
	add_child_autofree(viewport)
	_screen = ChooseHeroScreen.new()
	_screen.starts_itself = false
	_screen.navigate = func(scene: String) -> void: _went_to.append(scene)
	viewport.add_child(_screen)
	_screen.size = SCREEN
	_screen.begin()
	await wait_process_frames(2)


func _click(target: Control) -> void:
	var spot: Vector2 = target.get_global_rect().get_center()
	await _move_to(spot)
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = spot
		click.global_position = spot
		_screen.get_viewport().push_input(click)
	await wait_process_frames(1)


func _move_to(spot: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = spot
	motion.global_position = spot
	_screen.get_viewport().push_input(motion)
	await wait_process_frames(1)


func _take_the_cursor_away() -> void:
	if is_instance_valid(_screen) and _screen.is_inside_tree():
		var motion: InputEventMouseMotion = InputEventMouseMotion.new()
		motion.position = Vector2(-10, -10)
		motion.global_position = Vector2(-10, -10)
		_screen.get_viewport().push_input(motion)


func _press(keycode: Key) -> void:
	for pressed: bool in [true, false]:
		var key: InputEventKey = InputEventKey.new()
		key.keycode = keycode
		key.physical_keycode = keycode
		key.pressed = pressed
		_screen.get_viewport().push_input(key)
	await wait_process_frames(1)


## A run saved to SAVE, as the main menu would find it, and its data.
func _save_a_run() -> Dictionary:
	var data: Dictionary = SavedRun.data_of(Run.debug(5), RunFlow.Screen.STAGE_MAP, RunFlow.Screen.STAGE_MAP)
	assert_true(SavedRun.write(data, SAVE))
	return SavedRun.read(SAVE)


func _has_picture(row: Control) -> bool:
	for child: Node in row.get_children():
		if child is TextureRect and (child as TextureRect).texture != null:
			return true
	return false
