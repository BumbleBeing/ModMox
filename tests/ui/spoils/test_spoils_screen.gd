extends GutTest
## The Spoils screen (milestone 18, signed off as prototypes/spoils_screen): "Found Items",
## the gold won on parchment, any Item beside it (milestone 24), a Card Face for each card won
## glowing its Rarity, the reveal, and Continue on to the Stage Map.

const SCREEN: Vector2 = Vector2(1920, 1080)
const BIG_GULP: String = "res://content/potions/big_gulp.tres"
const STRONG: String = "res://content/mods/strong.tres"
const LIONSGUARD_HELM: String = "res://content/armor/lionsguard_helm.tres"

var _run: Run
var _screen: SpoilsScreen
var _went_to: Array[String] = []


func before_each() -> void:
	_went_to = []
	RunFlow.clear()
	_run = Run.debug(7)
	RunFlow.start(_run)
	RunFlow.finish_intro()


func after_each() -> void:
	RunFlow.clear()
	await wait_process_frames(2)


## Wins the first encounter on the first choices from the Start Node.
func _win_an_encounter() -> void:
	while not _run.stage_visit.must_play():
		if _run.stage_visit.must_take():
			_run.take_from_trove(0)
		if _run.stage_visit.must_answer():
			_run.answer_in_passing()
		_run.move_to(_run.stage_visit.choices()[0])
	RunFlow.arrive()
	assert_eq(RunFlow.finish_encounter(true), RunFlow.Screen.SPOILS)


## Walks to the Boss, winning every encounter, and beats it.
func _beat_the_boss() -> void:
	while _run.stage_visit.node().kind != StageMap.Kind.BOSS:
		if _run.stage_visit.must_play():
			_run.record_encounter(true)
		else:
			if _run.stage_visit.must_take():
				_run.take_from_trove(0)
			if _run.stage_visit.must_answer():
				_run.answer_in_passing()
			_run.move_to(_run.stage_visit.choices()[0])
	RunFlow.arrive()
	assert_eq(RunFlow.finish_encounter(true), RunFlow.Screen.SPOILS)


## Opens the screen in a viewport of its own, so that a pushed click reaches it as a real
## one does.
func _open(paced: bool = false) -> void:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(SCREEN)
	viewport.gui_disable_input = false
	add_child_autofree(viewport)
	_screen = SpoilsScreen.new()
	_screen.starts_itself = false
	_screen.navigate = func(scene: String) -> void: _went_to.append(scene)
	_screen.is_paced = paced
	_screen.game_speed = GameSpeed.Speed.BLAZING
	viewport.add_child(_screen)
	_screen.size = SCREEN
	_screen.set_process(false)
	_screen.begin(_run)
	await wait_process_frames(2)


## S1: after a win the screen reads "Found Items", shows the gold won and a Card Face for
## each card won, in order, and an Item panel only when the win paid an Item (milestone 24).
func test_the_screen_shows_what_the_win_paid() -> void:
	_win_an_encounter()
	await _open()
	var paid: Spoils = _run.last_spoils

	assert_eq(_screen.heading(), "Found Items")
	assert_eq(_screen.gold_text(), "+%d" % paid.gold)
	var names: Array[String] = []
	for card: MmRunCard in paid.cards:
		names.append(card.base.name)
	assert_eq(_screen.card_names(), names)
	assert_eq(_screen.card_faces().size(), paid.cards.size())
	assert_eq(_screen.item_panel() != null, paid.item != null)


## S4: while the reveal plays, Continue cannot be clicked; once it ends, the count reads the
## gold won and Continue opens the Stage Map.
func test_continue_works_only_once_the_reveal_is_over() -> void:
	_win_an_encounter()
	await _open(true)

	assert_true(_screen.is_revealing())
	_screen.advance(0.4)
	assert_true(_screen.is_revealing())
	assert_ne(_screen.gold_text(), "+%d" % _run.last_spoils.gold, "the count is still going up")
	await _click(_screen.continue_button())
	assert_eq(_went_to, [] as Array[String])

	_screen.advance(10.0)
	assert_false(_screen.is_revealing())
	assert_eq(_screen.gold_text(), "+%d" % _run.last_spoils.gold)
	await _click(_screen.continue_button())
	assert_eq(_went_to, [Screens.STAGE_MAP] as Array[String])


## S6: Continue opens the Stage Map, whose Run Bar shows the gold paid.
func test_continue_opens_the_stage_map_with_the_gold() -> void:
	_win_an_encounter()
	var paid: int = _run.last_spoils.gold
	await _open()

	await _click(_screen.continue_button())

	assert_eq(_went_to, [Screens.STAGE_MAP] as Array[String])
	var map: StageMapScreen = StageMapScreen.new()
	map.starts_itself = false
	add_child_autofree(map)
	map.size = SCREEN
	map.set_process(false)
	map.begin(_run)
	assert_eq(map.run_bar().gold_text(), str(paid))


## S6: after a Boss before the fifth, Continue opens the next Tier's Stage Intro
## (milestone 19), its Stage entered, when a Ready Stage stands there (milestone 29).
func test_after_a_boss_continue_opens_the_next_tiers_stage_intro() -> void:
	_run = Run.debug(7, null, Run.FIRST_TIER, ContentStages.all())
	RunFlow.start(_run)
	RunFlow.finish_intro()
	_beat_the_boss()
	await _open()

	await _click(_screen.continue_button())

	assert_null(_screen.go_on_dialog(), "Nothing is asked.")
	assert_eq(_went_to, [Screens.STAGE_INTRO] as Array[String])
	assert_eq(_run.stage_visit.tier, 2)


## KS1 (milestone 29): when no Ready Stage is left at the next Tier, Continue asks in a dialog
## drawn as the main menu's are, and goes nowhere yet.
func test_with_no_ready_stage_ahead_continue_asks_whether_to_go_on() -> void:
	_beat_the_boss()
	await _open()

	await _click(_screen.continue_button())

	assert_eq(_went_to, [] as Array[String])
	var dialog: MenuDialog = _screen.go_on_dialog()
	assert_not_null(dialog)
	assert_eq(dialog.title_text(), "Coming Soon")
	assert_eq(dialog.body_text(), "Go on to the next stage, or end the run?")
	assert_not_null(dialog.button("Next Stage"))
	assert_not_null(dialog.button("End Run"))
	assert_lt(dialog.button("Next Stage").global_position.x, dialog.button("End Run").global_position.x,
			"Next Stage stands on the left.")
	assert_true(dialog.get_global_rect().encloses(_screen.get_global_rect()), "It dims the whole screen.")


## KS2: Next Stage opens the drawn Stage's Stage Intro at the next Tier.
func test_next_stage_opens_the_stage_intro_at_the_next_tier() -> void:
	_beat_the_boss()
	await _open()
	await _click(_screen.continue_button())

	await _click(_screen.go_on_dialog().button("Next Stage"))

	assert_eq(_went_to, [Screens.STAGE_INTRO] as Array[String])
	assert_eq(_run.stage_visit.tier, 2)
	assert_eq(_run.stages_beaten().size(), 1)


## KS2: End Run opens Run Won, the run won.
func test_end_run_opens_run_won() -> void:
	_beat_the_boss()
	await _open()
	await _click(_screen.continue_button())

	await _click(_screen.go_on_dialog().button("End Run"))

	assert_eq(_went_to, [Screens.RUN_WON] as Array[String])
	assert_true(_run.is_won())


## A real click on the middle of [param target], through the input pipeline.
func _click(target: Control) -> void:
	var spot: Vector2 = target.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = spot
		click.global_position = spot
		_screen.get_viewport().push_input(click)
	await wait_process_frames(1)
