extends GutTest
## The Stage Map screen (milestone 17, signed off as prototypes/stage_map_screen): clicking a
## glowing Node to glide there, the view following, encounters opening the Deckbox, the
## walked Path drawn apart, hover labels, the Boss's Node and the Run Bar. The "Run won"
## notice it once showed gave way to Run Won (milestone 19).

var _run: Run
var _screen: StageMapScreen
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


func _open() -> void:
	_screen = StageMapScreen.new()
	_screen.starts_itself = false
	_screen.navigate = func(scene: String) -> void: _went_to.append(scene)
	add_child_autofree(_screen)
	_screen.size = StageMapLayout.SCREEN
	_screen.set_process(false)
	_screen.begin(_run)
	await wait_process_frames(1)


## Clicks the Node [param id] and lets the glide run to its end.
func _go_to(id: int) -> void:
	assert_true(_screen.click_at(_screen.node_spot(id)), "Node %d glows" % id)
	_screen.advance(10.0)


## Walks the run's Hero, recording any encounter on the way as won, until a Chaos Node is among
## the Nodes they may move to, and says which.
func _a_chaos_node_ahead() -> int:
	while _run.stage_visit.node().kind != StageMap.Kind.BOSS:
		if _run.stage_visit.must_play():
			_run.record_encounter(true)
			continue
		for id: int in _run.stage_visit.choices():
			if _run.stage_visit.map.nodes[id].kind == StageMap.Kind.CHAOS:
				return id
		if _run.stage_visit.must_take():
			_run.take_from_trove(0)
		if _run.stage_visit.must_answer():
			_run.answer_in_passing()
		_run.move_to(_run.stage_visit.choices()[0])
	assert_true(false, "the walk meets a Chaos Node")
	return -1


## Walks the first Node offered until the Hero arrives at an encounter, passing any Store
## that opens on the way as though it were left at once, and answering any Dilemma in passing.
func _walk_to_an_encounter() -> void:
	while not _run.stage_visit.must_play():
		_went_to.clear()
		if _run.stage_visit.must_answer():
			assert_eq(_run.answer_in_passing(), "")
			RunFlow.finish_dilemma()
		_go_to(_run.stage_visit.choices()[0])


## S2: a click on a glowing Node glides the Portrait and the view there.
func test_a_click_on_a_glowing_node_glides_the_hero_there() -> void:
	await _open()
	var start: Vector2 = _screen.hero_spot()
	var going: int = _run.stage_visit.choices()[0]

	assert_true(_screen.click_at(_screen.node_spot(going)))
	_screen.advance(0.3)

	assert_true(_screen.is_gliding())
	assert_ne(_screen.hero_spot(), start)
	assert_eq(_run.stage_visit.current, _run.stage_visit.map.start().id, "The Hero arrives only at the glide's end.")
	_screen.advance(10.0)
	assert_false(_screen.is_gliding())
	assert_eq(_run.stage_visit.current, going)
	assert_eq(_screen.hero_spot(), _screen.node_spot(going))


## S2: clicks during the glide do nothing.
func test_clicks_during_a_glide_do_nothing() -> void:
	await _open()
	var choices: Array[int] = _run.stage_visit.choices()
	_screen.click_at(_screen.node_spot(choices[0]))
	_screen.advance(0.1)

	assert_false(_screen.click_at(_screen.node_spot(choices[1])))
	assert_true(_screen.glowing().is_empty(), "Nothing glows while the Hero glides.")
	_screen.advance(10.0)
	assert_eq(_run.stage_visit.current, choices[0])


## S3: a click on any other Node does nothing.
func test_a_click_on_a_node_that_does_not_glow_does_nothing() -> void:
	await _open()
	var far: MapNode = _run.stage_visit.map.in_row(3)[0]

	assert_false(_screen.click_at(_screen.node_spot(far.id)))
	assert_false(_screen.click_at(_screen.node_spot(_run.stage_visit.current)))
	assert_false(_screen.is_gliding())


## S1: the view follows the Hero up the map.
func test_the_view_follows_the_hero_up_the_map() -> void:
	await _open()
	assert_eq(_screen.scroll_row(), 1.0)

	_go_to(_run.stage_visit.choices()[0])

	assert_almost_eq(_screen.scroll_row(), 2.0, 0.01)


## S4: arriving at an encounter opens the Deckbox with Start and that Node's Villain.
func test_arriving_at_an_encounter_opens_the_deckbox_against_its_villain() -> void:
	await _open()

	_walk_to_an_encounter()

	assert_eq(_went_to, [Screens.DECKBOX] as Array[String])
	assert_true(StageMap.is_encounter(_run.stage_visit.node()))
	assert_eq(RunFlow.villain, _run.stage_visit.meeting)


## S4: after the encounter the Stage Map opens with the Hero there and Hearts updated.
func test_after_an_encounter_the_map_shows_the_hero_there_with_hearts_updated() -> void:
	await _open()
	_walk_to_an_encounter()
	var at: int = _run.stage_visit.current
	_screen.queue_free()
	_went_to.clear()

	assert_eq(RunFlow.finish_encounter(false), RunFlow.Screen.STAGE_MAP)
	await _open()

	assert_eq(_screen.hero_spot(), _screen.node_spot(at))
	assert_eq(_screen.run_bar().hearts_shown(), [true, true, false] as Array[bool])
	assert_false(_screen.glowing().is_empty(), "The Hero may move on.")


## Milestone 24 (ST10): arriving at a Store opens the Store.
func test_arriving_at_a_store_opens_the_store() -> void:
	await _open()

	_go_to(_run.stage_visit.choices()[0])

	assert_eq(_run.stage_visit.node().kind, StageMap.Kind.STORE)
	assert_eq(_went_to, [Screens.STORE] as Array[String])


## Milestone 25 (WS7): arriving at a Workshop opens the Workshop.
func test_arriving_at_a_workshop_opens_the_workshop() -> void:
	await _open()

	for id: int in _run.stage_visit.choices():
		if _run.stage_visit.map.nodes[id].kind == StageMap.Kind.WORKSHOP:
			_go_to(id)

	assert_eq(_run.stage_visit.node().kind, StageMap.Kind.WORKSHOP)
	assert_eq(_went_to, [Screens.WORKSHOP] as Array[String])


## S5: arriving at any other Node, such as a Chaos Node that holds no Dilemma, opens nothing.
func test_arriving_anywhere_else_opens_nothing() -> void:
	_run.dilemmas.clear()
	var chaos: int = _a_chaos_node_ahead()
	await _open()

	_go_to(chaos)

	assert_eq(_run.stage_visit.node().kind, StageMap.Kind.CHAOS)
	assert_true(_went_to.is_empty())
	assert_false(_screen.glowing().is_empty())


## S9: the Run Bar shows the Stage, Tier, Hearts and gold.
func test_the_run_bar_shows_the_stage_tier_hearts_and_gold() -> void:
	_run.hearts = 2
	_run.gold = 135
	await _open()
	var bar: RunBar = _screen.run_bar()

	assert_eq(bar.stage_text(), _run.stage_visit.stage.name)
	assert_eq(bar.tier_text(), "Tier 1")
	assert_eq(bar.hearts_shown(), [true, true, false] as Array[bool])
	assert_eq(bar.gold_text(), "135")


## S9: Satchel opens the Satchel over the map and goes nowhere (milestone 24, where it did
## nothing before); Deckbox opens the Deckbox with Close, which returns here.
func test_satchel_opens_the_satchel_and_deckbox_opens_the_deckbox_with_close() -> void:
	await _open()
	var bar: RunBar = _screen.run_bar()

	bar.button(RunBar.SATCHEL).pressed.emit()
	assert_true(_went_to.is_empty())
	assert_true(_screen.satchel().is_open())
	_screen.satchel().close()
	bar.button(RunBar.DECKBOX).pressed.emit()

	assert_eq(_went_to, [Screens.DECKBOX] as Array[String])
	assert_null(RunFlow.villain)
	assert_eq(RunFlow.back_from_deckbox, RunFlow.Screen.STAGE_MAP)


## A real click, through the input pipeline, sets the Hero off.
func test_a_real_click_on_a_glowing_node_sets_the_hero_off() -> void:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(StageMapLayout.SCREEN)
	viewport.gui_disable_input = false
	add_child_autofree(viewport)
	_screen = StageMapScreen.new()
	_screen.starts_itself = false
	_screen.navigate = func(scene: String) -> void: _went_to.append(scene)
	viewport.add_child(_screen)
	_screen.size = StageMapLayout.SCREEN
	_screen.set_process(false)
	_screen.begin(_run)
	await wait_process_frames(3)
	var spot: Vector2 = _screen.node_spot(_run.stage_visit.choices()[0])

	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = spot
		click.global_position = spot
		viewport.push_input(click)

	assert_true(_screen.is_gliding())
