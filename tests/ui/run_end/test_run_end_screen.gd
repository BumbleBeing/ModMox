extends GutTest
## Run Won and Run Lost (milestone 19, signed off as step 2 of prototypes/run_ends): "Trial
## won" with the five Stages, the gold and the Hearts; "Trial lost" with the Villain that took
## the last Heart and the Stages beaten; the discs, still or breathing, in their Stages'
## colors; the reveal; and where each button leads. Milestone 29: Run Won after End Run shows
## only the Stages played, a Stage played twice as a disc each time, and its Main Menu leads
## to the main menu.

const SCREEN: Vector2 = Vector2(1920, 1080)
const KITTY_KEEP: String = "res://content/stages/kitty_keep.tres"

var _screen: RunEndScreen
var _went_to: Array[String] = []


func before_each() -> void:
	_went_to = []
	RunFlow.clear()


func after_each() -> void:
	RunFlow.clear()
	RunEndScreen.has_left = false
	StageMapScreen.has_left = false
	await wait_process_frames(2)


## A run that has beaten all five Bosses, begun in Kitty Keep, every Stage Ready.
func _won_run() -> Run:
	var run: Run = Run.debug(7, load(KITTY_KEEP) as StageDefinition, Run.FIRST_TIER, ContentStages.all())
	run.record_encounter(false)
	while not run.is_won():
		if run.is_stage_beaten():
			run.enter_next_stage()
		elif run.stage_visit.must_play():
			run.record_encounter(true)
		else:
			if run.stage_visit.must_take():
				run.take_from_trove(0)
			if run.stage_visit.must_answer():
				run.answer_in_passing()
			run.move_to(run.stage_visit.choices()[0])
	RunFlow.start(run)
	return run


## A run of Kitty Keep alone ended with End Run after [param stages] Stages, every encounter
## on the way won.
func _ended_run(stages: int) -> Run:
	var run: Run = Run.debug(7)
	while true:
		if run.is_stage_beaten():
			if run.stages_played().size() == stages:
				break
			run.go_on_to_next_stage()
		elif run.stage_visit.must_play():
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


## A run whose last Heart was taken at [param tier]: by its Boss, or by the first Villain
## met there when [param to_the_boss] is off.
func _lost_run(tier: int, to_the_boss: bool) -> Run:
	var run: Run = Run.debug(7, load(KITTY_KEEP) as StageDefinition, tier)
	while not run.stage_visit.must_play() or (to_the_boss and run.stage_visit.node().kind != StageMap.Kind.BOSS):
		if run.stage_visit.must_play():
			run.record_encounter(true)
		else:
			if run.stage_visit.must_take():
				run.take_from_trove(0)
			if run.stage_visit.must_answer():
				run.answer_in_passing()
			run.move_to(run.stage_visit.choices()[0])
	run.hearts = 1
	run.record_encounter(false)
	RunFlow.start(run)
	return run


## Opens the screen in a viewport of its own, so that a pushed click reaches it as a real
## one does.
func _open(run: Run, won: bool, paced: bool = false) -> void:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(SCREEN)
	viewport.gui_disable_input = false
	add_child_autofree(viewport)
	_screen = RunEndScreen.new()
	_screen.is_won = won
	_screen.starts_itself = false
	_screen.navigate = func(scene: String) -> void: _went_to.append(scene)
	_screen.is_paced = paced
	_screen.game_speed = GameSpeed.Speed.BLAZING
	viewport.add_child(_screen)
	_screen.size = SCREEN
	_screen.set_process(false)
	_screen.begin(run)
	await wait_process_frames(2)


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


## KS5 (milestone 29): Run Won's button reads Main Menu and opens the main menu, and no run
## reaches the Credits.
func test_run_won_main_menu_opens_the_main_menu() -> void:
	await _open(_won_run(), true)

	await _click(_screen.button())

	assert_eq(_screen.button().text, "Main Menu")
	assert_eq(_went_to, [Screens.MENU] as Array[String])
	assert_null(RunFlow.run, "The run is over.")


## KS4: Run Won after End Run shows only the Stages played, their discs centered.
func test_run_won_after_end_run_shows_only_the_stages_played_centered() -> void:
	for stages: int in [1, 2]:
		var run: Run = _ended_run(stages)
		await _open(run, true)

		var discs: Array[RunEndDisc] = _screen.stage_discs()
		assert_eq(discs.size(), stages)
		var middle: float = (discs[0].get_global_rect().get_center().x + discs[-1].get_global_rect().get_center().x) / 2.0
		assert_almost_eq(middle, SCREEN.x / 2.0, 1.0, "%d disc(s) centered" % stages)
		assert_eq(_screen.gold_text(), str(run.gold))
		assert_eq(_screen.plates().size(), 2)


## KS3: a Stage played twice shows on Run Won as a disc for each time, each with its Boss.
func test_a_stage_played_twice_shows_a_disc_each_time_on_run_won() -> void:
	var run: Run = _ended_run(2)
	await _open(run, true)

	assert_eq(_screen.texts(), ["Trial won", "Kitty Keep", "Kitty Keep"] as Array[String])
	for index: int in 2:
		assert_eq(_screen.stage_discs()[index].portrait, run.stages_played()[index].boss.sprite)


## KS3: a Stage played twice shows on Run Lost as a disc for each time it was beaten.
func test_a_stage_played_twice_shows_a_disc_each_time_on_run_lost() -> void:
	var run: Run = _lost_run(3, true)
	await _open(run, false)

	assert_eq(_screen.texts().slice(3), ["Stages beaten", "Kitty Keep", "Kitty Keep"])
	assert_eq(_screen.stage_discs().size(), 2)


## S4: a Villain that is not a Boss stands in the Portrait frame.
func test_run_lost_to_another_villain_shows_it_in_the_portrait_frame() -> void:
	var run: Run = _lost_run(2, false)
	await _open(run, false)

	assert_null(_screen.villain_disc())
	assert_not_null(_screen.villain_frame())
	assert_eq((_screen.villain_frame().get_child(0) as TextureRect).texture, run.fell_to.sprite)
	assert_eq(_screen.texts()[1], run.fell_to.name)


## S4: lost at Tier 1, the heading and the row are left out.
func test_run_lost_at_tier_one_leaves_out_the_stages_beaten() -> void:
	var run: Run = _lost_run(1, true)
	await _open(run, false)

	assert_false(_screen.texts().has("Stages beaten"))
	assert_eq(_screen.stage_discs().size(), 0)
	assert_eq(_screen.texts(), ["Trial lost", run.fell_to.name, "Kitty Keep, Tier 1"] as Array[String])


## S4: Main Menu goes to the main menu, and the run is over.
func test_run_lost_main_menu_goes_to_the_main_menu() -> void:
	await _open(_lost_run(2, true), false)

	await _click(_screen.button())

	assert_eq(_screen.button().text, "Main Menu")
	assert_eq(_went_to, [Screens.MENU] as Array[String])
	assert_null(RunFlow.run)
	assert_true(StageMapScreen.has_left, "The menu's --stage-map does not open the ended run again.")


## S7: the gold ends on the gold held, and the button takes no clicks until it has come in.
func test_the_gold_counts_up_and_the_button_waits_for_the_reveal() -> void:
	var run: Run = _won_run()
	await _open(run, true, true)

	_screen.advance(RunEndReveal.part_at(Villain.TIERS) + 0.1)
	assert_between(int(_screen.gold_text()), 1, run.gold - 1, "Counting up.")
	assert_eq(_screen.button().mouse_filter, Control.MOUSE_FILTER_IGNORE)

	_screen.advance(10.0)

	assert_eq(_screen.gold_text(), str(run.gold))
	assert_eq(_screen.button().mouse_filter, Control.MOUSE_FILTER_STOP)
	await _click(_screen.button())
	assert_eq(_went_to, [Screens.MENU] as Array[String])


## VA9 (milestone 32): Trial won says what the Vault holds now that the run's gold is in it,
## and says nothing of the Vault for a run that paid nothing in.
func test_run_won_says_what_the_vault_holds_when_the_run_paid_in() -> void:
	var folder: String = "user://test_run_end_screen/"
	var profile: String = folder + "profile.json"
	Profile.load_from(profile).pay_in(1000, "an_earlier_run.jsonl")
	for is_debug: bool in [false, true]:
		RunFlow.use_storage("", "", profile)
		var run: Run = _ended_run(1)
		run.is_debug = is_debug
		RunFlow.finish_spoils()
		await _open(run, true)

		var held: int = Profile.load_from(profile).vault()
		assert_eq(held, 1000 + run.gold)
		assert_eq(_screen.texts().any(func(text: String) -> bool: return text.contains(str(held))), not is_debug)
	RunFlow.use_storage("", "")
	DirAccess.remove_absolute(profile)
	DirAccess.remove_absolute(folder)


func test_each_screen_is_its_scene() -> void:
	for pair: Array in [[Screens.RUN_WON, true], [Screens.RUN_LOST, false]]:
		var scene: Node = (load(pair[0]) as PackedScene).instantiate()
		assert_true(scene is RunEndScreen)
		assert_eq((scene as RunEndScreen).is_won, pair[1])
		scene.free()
