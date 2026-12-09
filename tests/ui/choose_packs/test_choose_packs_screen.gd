extends GutTest
## Choose your Packs (game ADR 0124, signed off from prototypes/choose_packs): a click on a
## Pack takes it, the second offer follows the first pick, and after the second pick the
## deckbuilder opens on the first Deck (CP12). Its Pause Menu's Quit keeps the offers (CP7).

const SCREEN: Vector2 = Vector2(1920, 1080)
const FOLDER: String = "user://test_choose_packs/"
const SAVE: String = FOLDER + "run.json"
const LOGS: String = FOLDER + "logs/"

var _screen: ChoosePacksScreen
var _went_to: Array[String] = []


func before_each() -> void:
	_went_to = []
	RunFlow.clear()
	DirAccess.make_dir_recursive_absolute(LOGS)
	RunFlow.use_storage(SAVE, LOGS)
	RunFlow.start(Run.begin(7, ContentHeroes.named("koth")))


func after_each() -> void:
	_take_the_cursor_away()
	RunFlow.clear()
	RunFlow.use_storage("", "")
	ChoosePacksScreen.has_left = false
	for folder: String in [LOGS, FOLDER]:
		for file: String in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder + file)
		DirAccess.remove_absolute(folder)
	await wait_process_frames(2)


## The screen offers the run's first three Packs, and a click on one takes it: the second
## offer follows, and the screen stays.
func test_a_click_on_a_pack_takes_it_and_the_second_offer_follows() -> void:
	var first: Array[Pack] = RunFlow.run.pack_offers.first_offer()
	await _open()
	assert_eq(_screen.offered(), first)

	await _click(_screen.pack_at(1))

	assert_eq(RunFlow.run.pack_offers.taken(), [first[1]] as Array[Pack])
	assert_eq(_screen.offered(), RunFlow.run.pack_offers.second_offer())
	assert_eq(_went_to, [] as Array[String])


## CP12: after the second pick the deckbuilder opens on the first Deck.
func test_the_second_pick_opens_the_deckbuilder_on_the_first_deck() -> void:
	await _open()
	await _click(_screen.pack_at(0))

	await _click(_screen.pack_at(2))

	assert_eq(_went_to, [Screens.DECKBUILDER] as Array[String])
	assert_true(RunFlow.is_editing)
	assert_eq(RunFlow.deck_to_edit, RunFlow.run.deckbox.active())
	assert_eq(RunFlow.run.deckbox.active().name, "%s & %s" % [
		RunFlow.run.pack_offers.taken()[0].name, RunFlow.run.pack_offers.taken()[1].name])


## A run continued between the picks opens on the second offer.
func test_a_run_continued_between_the_picks_opens_on_the_second_offer() -> void:
	RunFlow.take_pack(2)
	RunFlow.quit()
	RunFlow.continue_run(SavedRun.read(SAVE))

	await _open()

	assert_eq(_screen.offered(), RunFlow.run.pack_offers.second_offer())


## CP7: Esc opens the Pause Menu, whose Quit leaves for the main menu with the run saved on
## Choose your Packs, the same offers kept.
func test_the_pause_menus_quit_keeps_the_offers() -> void:
	var first: Array[Pack] = RunFlow.run.pack_offers.first_offer()
	await _open()
	await _press(KEY_ESCAPE)
	assert_true(_screen.run_pause.is_open())

	_screen.run_pause.quit.call()

	assert_eq(_went_to, [Screens.MENU] as Array[String])
	var saved: SavedRun = SavedRun.from_data(SavedRun.read(SAVE))
	assert_eq(saved.screen, RunFlow.Screen.CHOOSE_PACKS)
	assert_eq(saved.run.pack_offers.first_offer(), first)


func _open() -> void:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(SCREEN)
	viewport.gui_disable_input = false
	add_child_autofree(viewport)
	_screen = ChoosePacksScreen.new()
	_screen.starts_itself = false
	_screen.navigate = func(scene: String) -> void: _went_to.append(scene)
	viewport.add_child(_screen)
	_screen.size = SCREEN
	_screen.begin(RunFlow.run)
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
	await wait_process_frames(2)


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
