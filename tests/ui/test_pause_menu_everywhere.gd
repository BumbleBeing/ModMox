extends GutTest
## Milestone 28: the Pause Menu on every screen but the main menu. Escape opens it, newly on
## Choose your Hero, the deckbuilder, the Stage Intro, Run Won, Run Lost, the Credits and Art
## Attribution, after closing whatever window Escape closes; the screen beneath takes nothing
## while it is open. Outside a run, and once a run has ended, it has no Abandon Run and Quit
## goes at once; the deckbuilder's Quit asks first when the Deck has unsaved changes. Keys
## and clicks are pushed through a viewport, as real ones arrive.

const SCREEN: Vector2 = Vector2(1920, 1080)
const FOLDER: String = "user://test_pause_menu_everywhere/"
const SAVE: String = FOLDER + "run.json"
const SETTINGS: String = FOLDER + "settings.cfg"
const KITTY_KEEP: String = "res://content/stages/kitty_keep.tres"
const DECK_WARNING: String = "Quit to the main menu?\nYour changes to this deck will be lost."

var _went_to: Array[String] = []
var _viewport: SubViewport = null


func before_each() -> void:
	_went_to = []
	DirAccess.make_dir_recursive_absolute(FOLDER)
	RunFlow.clear()
	RunFlow.use_storage(SAVE, "")


func after_each() -> void:
	RunFlow.clear()
	RunFlow.use_storage("", "")
	ChooseHeroScreen.has_left = false
	RunEndScreen.has_left = false
	StageMapScreen.has_left = false
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER + file)
	DirAccess.remove_absolute(FOLDER)
	await wait_process_frames(2)


## P1: Escape opens and closes it on each screen that newly has one.
func test_escape_opens_and_closes_it_on_every_new_screen() -> void:
	await _assert_escape_opens_and_closes("Choose your Hero", await _choose_hero())
	await _assert_escape_opens_and_closes("the deckbuilder opened alone", await _deckbuilder_alone())
	await _assert_escape_opens_and_closes("the Stage Intro", await _stage_intro())
	await _assert_escape_opens_and_closes("the Credits", await _credits())
	_start_run()
	await _assert_escape_opens_and_closes("the deckbuilder in a run", await _deckbuilder_in_a_run())
	RunFlow.clear()
	await _assert_escape_opens_and_closes("Run Won", await _run_end(_ended_run(), true))
	RunFlow.clear()
	await _assert_escape_opens_and_closes("Run Lost", await _run_end(_lost_run(), false))

	assert_eq(_went_to, [] as Array[String], "Escape leaves no screen.")


## P2: outside a run, Resume, Settings and Quit to main menu, with no Run Seed.
func test_outside_a_run_there_is_no_abandon_run_nor_run_seed() -> void:
	var screens: Array[Control] = []
	screens.append(await _choose_hero())
	screens.append(await _credits())
	screens.append(await _deckbuilder_alone())

	for screen: Control in screens:
		var pause: RunPause = _pause_of(screen)
		pause.open()
		assert_eq(pause.menu().button_names(), [PauseMenu.RESUME, PauseMenu.SETTINGS, PauseMenu.QUIT] as Array[String],
			screen.name)
		assert_null(pause.menu().run_seed_label(), screen.name)


## P4: while it is open, Choose your Hero's arrows and Enter do nothing.
func test_while_it_is_open_choose_your_hero_takes_no_keys() -> void:
	var screen: ChooseHeroScreen = await _choose_hero()
	var hero: NamedHero = screen.hero()
	await _press(screen, KEY_ESCAPE)

	await _press(screen, KEY_RIGHT)
	await _press(screen, KEY_ENTER)

	assert_eq(screen.hero(), hero)
	assert_eq(_went_to, [] as Array[String])
	assert_null(RunFlow.run)


## P4: while it is open, a click on the deckbuilder picks up no card.
func test_while_it_is_open_the_deckbuilder_takes_no_clicks() -> void:
	var screen: DeckbuilderScreen = await _deckbuilder_alone()
	await _press(screen, KEY_ESCAPE)
	var card: DeckbuilderCard = screen.working_deck().cards()[0]
	var at: Vector2 = screen.column_face(card).global_position + Vector2(40, 8)

	await _click(at, MOUSE_BUTTON_LEFT)
	await _click(at, MOUSE_BUTTON_LEFT, false)
	await _click(at, MOUSE_BUTTON_RIGHT)

	assert_null(screen.held_face())
	assert_null(screen.pinned())
	assert_eq(screen.selected_cards(), [] as Array[DeckbuilderCard])


## MS8 (Selecting several cards in the deckbuilder): one Escape lets go of the deckbuilder's
## Selected cards and its Pinned card together, and only the next opens the Pause Menu.
func test_escape_lets_the_deckbuilders_selected_and_pinned_cards_go_before_it_opens() -> void:
	var screen: DeckbuilderScreen = await _deckbuilder_alone()
	var cards: Array[DeckbuilderCard] = screen.working_deck().cards()
	var first: Vector2 = screen.column_face(cards[0]).global_position + Vector2(40, 8)
	var second: Vector2 = screen.column_face(cards[1]).global_position + Vector2(40, 8)
	await _click(first, MOUSE_BUTTON_LEFT)
	await _click(second, MOUSE_BUTTON_RIGHT)
	assert_eq(screen.selected_cards(), [cards[0]] as Array[DeckbuilderCard])
	assert_eq(screen.pinned(), cards[1])

	await _press(screen, KEY_ESCAPE)
	assert_eq(screen.selected_cards(), [] as Array[DeckbuilderCard], "The Selected cards are let go.")
	assert_null(screen.pinned(), "And the Pinned card with them.")
	assert_false(_pause_of(screen).is_open())

	await _click(first, MOUSE_BUTTON_LEFT)
	await _press(screen, KEY_ESCAPE)
	assert_eq(screen.selected_cards(), [] as Array[DeckbuilderCard], "With no card pinned too.")
	assert_false(_pause_of(screen).is_open())

	await _press(screen, KEY_ESCAPE)
	assert_true(_pause_of(screen).is_open(), "With neither, Escape opens the Pause Menu.")


## A press that is down when the Pause Menu opens is forgotten, since its release goes to
## the Pause Menu: once that has closed, a move of the mouse picks up no card.
func test_a_press_down_when_it_opens_on_the_deckbuilder_picks_up_no_card_after() -> void:
	var screen: DeckbuilderScreen = await _deckbuilder_alone()
	var card: DeckbuilderCard = screen.working_deck().cards()[0]
	var at: Vector2 = screen.column_face(card).global_position + Vector2(40, 8)
	await _click(at, MOUSE_BUTTON_LEFT, false)
	await _press(screen, KEY_ESCAPE)
	assert_true(_pause_of(screen).is_open())
	await _click(at, MOUSE_BUTTON_LEFT)
	await _press(screen, KEY_ESCAPE)
	assert_false(_pause_of(screen).is_open())

	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at + Vector2(200, 0)
	motion.global_position = motion.position
	_viewport.push_input(motion)
	await wait_process_frames(1)

	assert_null(screen.held_face(), "No card is picked up with no button down.")
	assert_eq(screen.selected_cards(), [] as Array[DeckbuilderCard])


## P5: outside a run Quit goes at once: from Choose your Hero to the main menu, a saved run
## left as it was.
func test_quit_from_choose_your_hero_leaves_a_saved_run_as_it_was() -> void:
	SavedRun.write(SavedRun.data_of(Run.debug(5), RunFlow.Screen.STAGE_MAP, RunFlow.Screen.STAGE_MAP), SAVE)
	var saved: Dictionary = SavedRun.read(SAVE)
	var screen: ChooseHeroScreen = await _choose_hero()
	screen.run_pause.open()

	screen.run_pause.menu().button(PauseMenu.QUIT).pressed.emit()

	assert_eq(_went_to, [Screens.MENU] as Array[String])
	assert_eq(SavedRun.read(SAVE), saved)


## P5: from the Credits Quit goes to the main menu at once.
func test_quit_from_the_credits_goes_to_the_main_menu() -> void:
	var screen: CreditsScreen = await _credits()
	screen.run_pause.open()

	screen.run_pause.menu().button(PauseMenu.QUIT).pressed.emit()

	assert_eq(_went_to, [Screens.MENU] as Array[String])


## P5: from Run Won and Run Lost Quit does what the screen's own button does, and leaves no
## saved run behind.
func test_quit_from_the_runs_end_leaves_no_saved_run() -> void:
	for is_won: bool in [true, false]:
		_went_to.clear()
		var run: Run = _ended_run() if is_won else _lost_run()
		# The run has ended: its save was deleted as it ended.
		SavedRun.delete(SAVE)
		var screen: RunEndScreen = await _run_end(run, is_won)
		screen.run_pause.open()

		screen.run_pause.menu().button(PauseMenu.QUIT).pressed.emit()

		assert_eq(_went_to, [Screens.MENU] as Array[String], "won" if is_won else "lost")
		assert_false(SavedRun.exists(SAVE), "won" if is_won else "lost")
		assert_null(RunFlow.run)


## P6: in a run, Quit from the Stage Intro saves the run there, and Continue reopens it.
func test_quit_from_the_stage_intro_saves_the_run_there() -> void:
	_start_run(false)
	var intro: StageIntro = await _stage_intro()
	intro.run_pause.open()

	intro.run_pause.menu().button(PauseMenu.QUIT).pressed.emit()

	assert_eq(_went_to, [Screens.MENU] as Array[String])
	assert_null(RunFlow.run)
	assert_eq(RunFlow.continue_run(SavedRun.read(SAVE)), RunFlow.Screen.STAGE_INTRO)


## P6: from the run's deckbuilder with nothing unsaved Quit goes at once, and Continue reopens
## the Deckbox.
func test_quit_from_the_runs_deckbuilder_goes_at_once_and_continue_reopens_the_deckbox() -> void:
	_start_run()
	var screen: DeckbuilderScreen = await _deckbuilder_in_a_run()
	screen.run_pause.open()

	screen.run_pause.menu().button(PauseMenu.QUIT).pressed.emit()

	assert_eq(_went_to, [Screens.MENU] as Array[String])
	assert_eq(RunFlow.continue_run(SavedRun.read(SAVE)), RunFlow.Screen.DECKBOX)


## P7: the deckbuilder's Quit with unsaved changes asks first; Back returns to the first
## page, and Quit leaves without saving the Deck. So in a run and opened alone.
func test_the_deckbuilders_quit_with_unsaved_changes_asks_first() -> void:
	for in_a_run: bool in [false, true]:
		_went_to.clear()
		var screen: DeckbuilderScreen = null
		if in_a_run:
			_start_run()
			screen = await _deckbuilder_in_a_run()
		else:
			screen = await _deckbuilder_alone()
		screen.working_deck().add_basic_land("Forest")
		screen.run_pause.open()
		var menu: PauseMenu = screen.run_pause.menu()

		menu.button(PauseMenu.QUIT).pressed.emit()
		assert_eq(menu.page(), PauseMenu.Page.QUIT)
		assert_eq(menu.heading_text(), DECK_WARNING)
		assert_eq(menu.button_names(), [PauseMenu.QUIT_NOW, PauseMenu.BACK] as Array[String])
		menu.button(PauseMenu.BACK).pressed.emit()
		assert_eq(menu.page(), PauseMenu.Page.MENU)
		assert_eq(_went_to, [] as Array[String])
		menu.button(PauseMenu.QUIT).pressed.emit()
		menu.button(PauseMenu.QUIT_NOW).pressed.emit()

		assert_eq(_went_to, [Screens.MENU] as Array[String])
		assert_true(screen.working_deck().has_unsaved_changes(), "The Deck was not saved.")


## P8: Abandon Run from the Stage Intro and the deckbuilder asks once, then ends the run.
func test_abandon_run_from_the_stage_intro_and_the_deckbuilder_ends_the_run() -> void:
	for on_intro: bool in [true, false]:
		_went_to.clear()
		var run: Run = _start_run(not on_intro)
		var screen: Control = null
		if on_intro:
			screen = await _stage_intro()
		else:
			screen = await _deckbuilder_in_a_run()
		var pause: RunPause = _pause_of(screen)
		pause.open()

		pause.menu().button(PauseMenu.ABANDON).pressed.emit()
		assert_eq(_went_to, [] as Array[String])
		pause.menu().button(PauseMenu.ABANDON_NOW).pressed.emit()

		assert_eq(_went_to, [Screens.MENU] as Array[String])
		assert_false(SavedRun.exists(SAVE))
		assert_eq(run.run_log.lines()[-1], {"kind": "run_ended", "how": "abandoned"})


## A debug run of Kitty Keep with Run Seed 31, saved to SAVE, past its Stage Intro unless
## [param past_the_intro] is off.
func _start_run(past_the_intro: bool = true) -> Run:
	var run: Run = Run.debug(31, load(KITTY_KEEP) as StageDefinition)
	RunFlow.start(run)
	if past_the_intro:
		RunFlow.finish_intro()
	return run


## A run of Kitty Keep with Run Seed 7 won by End Run after its first Stage.
func _ended_run() -> Run:
	var run: Run = Run.debug(7)
	while not run.is_stage_beaten():
		if run.stage_visit.must_play():
			run.record_encounter(true)
		else:
			if run.stage_visit.must_take():
				run.take_from_trove(0)
			if run.stage_visit.must_answer():
				run.answer_in_passing()
			run.move_to(run.stage_visit.choices()[0])
	run.end_run()
	RunFlow.start(run)
	return run


## A run with Run Seed 7 whose last Heart was taken by the first Villain met.
func _lost_run() -> Run:
	var run: Run = Run.debug(7, load(KITTY_KEEP) as StageDefinition)
	while not run.stage_visit.must_play():
		if run.stage_visit.must_take():
			run.take_from_trove(0)
		if run.stage_visit.must_answer():
			run.answer_in_passing()
		run.move_to(run.stage_visit.choices()[0])
	run.hearts = 1
	run.record_encounter(false)
	RunFlow.start(run)
	return run


func _choose_hero() -> ChooseHeroScreen:
	var screen: ChooseHeroScreen = ChooseHeroScreen.new()
	screen.starts_itself = false
	_show(screen)
	screen.begin()
	await wait_process_frames(1)
	return screen


func _credits() -> CreditsScreen:
	var screen: CreditsScreen = CreditsScreen.new()
	screen.starts_itself = false
	_show(screen)
	screen.begin()
	await wait_process_frames(1)
	return screen


func _stage_intro() -> StageIntro:
	var screen: StageIntro = StageIntro.new()
	screen.starts_itself = false
	_show(screen)
	screen.begin(RunFlow.run if RunFlow.run != null else Run.debug(31, load(KITTY_KEEP) as StageDefinition))
	await wait_process_frames(1)
	return screen


func _deckbuilder_alone() -> DeckbuilderScreen:
	var sample: Run = DeckbuilderSample.make()
	var screen: DeckbuilderScreen = DeckbuilderScreen.new()
	screen.starts_itself = false
	_show(screen)
	screen.begin(sample, sample.deckbox.active())
	await wait_process_frames(1)
	return screen


## The deckbuilder opened from the Deckbox of the run RunFlow holds, on its Active Deck.
func _deckbuilder_in_a_run() -> DeckbuilderScreen:
	RunFlow.open_deckbox()
	RunFlow.edit(RunFlow.run.deckbox.active())
	var screen: DeckbuilderScreen = DeckbuilderScreen.new()
	screen.starts_itself = false
	_show(screen)
	screen.begin(RunFlow.run, RunFlow.deck_to_edit)
	await wait_process_frames(1)
	return screen


func _run_end(run: Run, is_won: bool) -> RunEndScreen:
	var screen: RunEndScreen = RunEndScreen.new()
	screen.is_won = is_won
	screen.starts_itself = false
	_show(screen)
	screen.begin(run)
	await wait_process_frames(1)
	return screen


## Shows [param screen] in a viewport of its own, its navigate taken by the test. It fills
## the viewport at once, before it begins: the deckbuilder lays itself out as it begins.
func _show(screen: Control) -> void:
	screen.set("navigate", func(scene: String) -> void: _went_to.append(scene))
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(SCREEN)
	_viewport.gui_disable_input = false
	add_child_autofree(_viewport)
	_viewport.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Escape, pressed as a player presses it, opens [param screen]'s Pause Menu, which is over
## everything, and closes it again. The screen is then switched off, so the next screen's
## keys are the next screen's alone.
func _assert_escape_opens_and_closes(name: String, screen: Control) -> void:
	var pause: RunPause = _pause_of(screen)
	assert_not_null(pause, name)
	if pause == null:
		return
	assert_eq(pause.get_index(), screen.get_child_count() - 1, "It is over everything on %s." % name)
	await _press(screen, KEY_ESCAPE)
	assert_true(pause.is_open(), "Escape opens it on %s." % name)
	await _press(screen, KEY_ESCAPE)
	assert_false(pause.is_open(), "Escape closes it on %s." % name)
	screen.process_mode = Node.PROCESS_MODE_DISABLED


func _pause_of(screen: Control) -> RunPause:
	return screen.get("run_pause") as RunPause


## Presses and lets go of [param keycode] in [param screen]'s viewport.
func _press(screen: Control, keycode: Key) -> void:
	for pressed: bool in [true, false]:
		var key: InputEventKey = InputEventKey.new()
		key.keycode = keycode
		key.physical_keycode = keycode
		key.pressed = pressed
		screen.get_viewport().push_input(key)
	await wait_process_frames(1)


## Clicks [param button] at [param at] in the last screen's viewport, letting go unless
## [param lets_go] is off.
func _click(at: Vector2, button: MouseButton, lets_go: bool = true) -> void:
	var viewport: Viewport = _viewport
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	viewport.push_input(motion)
	for pressed: bool in ([true, false] if lets_go else [true]):
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = button
		click.pressed = pressed
		click.position = at
		click.global_position = at
		viewport.push_input(click)
	await wait_process_frames(1)
