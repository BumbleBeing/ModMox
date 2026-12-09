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


## CH6: Back returns to the main menu, and a saved run is still there to Continue.
func test_back_returns_to_the_main_menu_and_keeps_the_saved_run() -> void:
	var saved: Dictionary = _save_a_run()
	await _open()

	_screen.back_button().pressed.emit()

	assert_eq(_went_to, [Screens.MENU] as Array[String])
	assert_eq(SavedRun.read(SAVE), saved)
	assert_true(ChooseHeroScreen.has_left)


## Begin Run deletes the old save and begins a run with the Hero shown, its name, its Portrait
## and its Hero Color, from the rolled Run Seed. Choose your Packs opens, offering Packs that
## hold the Hero Color, where the new run is saved, and its Run Log's run_started line names
## the Hero (game ADR 0124).
func test_begin_run_begins_a_run_with_the_hero_shown() -> void:
	_save_a_run()
	await _open()
	_screen.roll_seed = func() -> int: return 77
	_screen.step(3)

	_screen.begin_button().pressed.emit()

	assert_eq(_went_to, [Screens.CHOOSE_PACKS] as Array[String])
	var run: Run = RunFlow.run
	assert_eq(run.hero, ContentHeroes.named("koth"))
	assert_eq(run.hero_name(), "Koth")
	assert_eq(run.run_seed, 77)
	assert_true(run.is_choosing_packs())
	for pack: Pack in run.pack_offers.offer():
		assert_true(pack.colors().has(MmCardTypes.CardColor.RED), pack.name)
	var saved: SavedRun = SavedRun.from_data(SavedRun.read(SAVE))
	assert_eq(saved.run.run_seed, 77, "The old run's save is gone, and the new run's is there.")
	assert_eq(saved.screen, RunFlow.Screen.CHOOSE_PACKS)
	assert_eq(run.run_log.lines()[1]["hero"], ContentHeroes.named("koth").resource_path)


## Enter begins the run as Begin Run does.
func test_enter_begins_the_run() -> void:
	await _open()
	_screen.step(-1)

	await _press(KEY_ENTER)

	assert_eq(_went_to, [Screens.CHOOSE_PACKS] as Array[String])
	assert_eq(RunFlow.run.hero, ContentHeroes.urza())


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
