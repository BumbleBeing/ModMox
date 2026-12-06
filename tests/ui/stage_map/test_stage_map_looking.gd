extends GutTest
## Looking along the Stage (game ADR 0121, signed off as prototypes/stage_map_scroll): Look
## ahead and Look back, a notch of the wheel and a click on the Stage Rail move the Stage Map's
## view a row at a time, counted from the Hero, and the return button at the rail's foot brings
## it back to them.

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


## The screen opened in a viewport of its own, so that real input reaches it through Godot's
## pipeline.
func _open_in_a_viewport() -> SubViewport:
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
	return viewport


## Walks the Hero [param rows] rows on through the first Node each time, before the screen
## opens: each encounter on the way won, each Dilemma answered and each Trove's first Item taken.
func _walk(rows: int) -> void:
	var visit: StageVisit = _run.stage_visit
	var row: int = visit.node().row + rows
	while visit.node().row < row:
		if visit.must_play():
			_run.record_encounter(true)
		elif visit.must_answer():
			assert_eq(_run.answer_in_passing(), "")
		elif visit.must_take():
			_run.take_from_trove(0)
		else:
			assert_eq(_run.move_to(visit.choices()[0]), "")
	if visit.must_play():
		_run.record_encounter(true)
	if visit.must_answer():
		_run.answer_in_passing()
	if visit.must_take():
		_run.take_from_trove(0)


func _key(viewport: SubViewport, keycode: Key) -> void:
	for pressed: bool in [true, false]:
		var key: InputEventKey = InputEventKey.new()
		key.keycode = keycode
		key.pressed = pressed
		viewport.push_input(key)


func _click(viewport: SubViewport, button: MouseButton, spot: Vector2) -> void:
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = button
		click.pressed = pressed
		click.position = spot
		click.global_position = spot
		click.factor = 1.0
		viewport.push_input(click)


## LA1: Look ahead moves the view a row up the Stage and Look back a row down, and neither
## goes past either end.
func test_look_ahead_and_look_back_move_the_view_a_row_and_stop_at_either_end() -> void:
	await _open()
	assert_eq(_screen.scroll_row(), 1.0, "The view opens on the Hero, at the Start.")

	_screen.look_ahead()
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), 2.0)

	_screen.look_back()
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), 1.0)

	_screen.look_back()
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), 1.0, "Never past the Start.")
	_screen.look_ahead()
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), 2.0, "A look back past the Start is not counted.")

	for step: int in StageMap.ROWS + 2:
		_screen.look_ahead()
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), float(StageMap.ROWS - 2), "Never past the row that frames the Boss.")
	_screen.look_back()
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), float(StageMap.ROWS - 3), "A look ahead past the Boss is not counted.")


## LA2: the rows are counted from the Hero, so looking back as many times as ahead puts the view
## on the Hero again, and the other way round.
func test_looking_back_as_far_as_ahead_puts_the_view_on_the_hero_again() -> void:
	_walk(3)
	await _open()
	var hero: float = _screen.scroll_row()
	assert_eq(hero, 4.0)

	_screen.look_ahead()
	_screen.look_ahead()
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), hero + 2.0)
	assert_true(_screen.is_looking())
	_screen.look_back()
	_screen.look_back()
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), hero)
	assert_false(_screen.is_looking())

	_screen.look_back()
	_screen.look_back()
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), hero - 2.0, "Back along the Path walked.")
	_screen.look_ahead()
	_screen.look_ahead()
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), hero)
	assert_false(_screen.is_looking())


## LA3: the return button is offered only while the view is off the Hero, and a click on it
## brings the view back to them.
func test_the_return_button_is_offered_only_while_looking_and_brings_the_view_back() -> void:
	_walk(3)
	await _open()
	var rail: StageRail = _screen.stage_rail()
	assert_false(rail.return_button().visible, "On the Hero, there is nothing to return to.")

	_screen.look_ahead()
	_screen.advance(1.0)
	assert_true(rail.return_button().visible, "Looking ahead.")
	rail.return_button().pressed.emit()
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), 4.0)
	assert_false(_screen.is_looking())
	assert_false(rail.return_button().visible)

	_screen.look_back()
	_screen.advance(1.0)
	assert_true(rail.return_button().visible, "Looking back.")
	rail.return_button().pressed.emit()
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), 4.0)
	assert_false(rail.return_button().visible)


## LA4: a click on a row of the Stage Rail moves the view so that row is framed where the Hero's
## is, stopping at the ends; a click on the Hero's row brings it back to them.
func test_a_click_on_a_row_of_the_stage_rail_moves_the_view_there() -> void:
	_walk(3)
	await _open()

	_screen.look_at_row(6)
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), 6.0)
	assert_true(_screen.is_looking())

	_screen.look_at_row(StageMap.ROWS)
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), float(StageMap.ROWS - 2), "The Boss's row frames the Boss.")
	_screen.look_back()
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), float(StageMap.ROWS - 3), "Counted from where the view rests.")

	_screen.look_at_row(1)
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), 1.0)

	_screen.look_at_row(4)
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), 4.0)
	assert_false(_screen.is_looking(), "The Hero's own row is the Hero.")


## LA5: while looking back, a click on a glowing Node in view sets the Hero off for the Node
## drawn there, and the view follows them again.
func test_a_click_on_a_glowing_node_while_looking_back_sets_the_hero_off_and_the_view_follows() -> void:
	_walk(2)
	await _open()
	_screen.look_back()
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), 2.0)
	var next: int = _run.stage_visit.choices()[0]
	var spot: Vector2 = _screen.node_spot(next)
	assert_eq(StageMapLayout.node_at(spot, _run.stage_visit, _screen.scroll_row()), next)

	assert_true(_screen.click_at(spot))
	assert_true(_screen.is_gliding())
	assert_false(_screen.is_looking(), "Setting off ends the look.")
	_screen.advance(10.0)

	assert_eq(_run.stage_visit.current, next)
	assert_eq(_screen.scroll_row(), StageMapLayout.framed_row(_run.stage_visit.node().row))


## LA6: under the Satchel, the Trove's window or the Pause Menu, and while the Hero glides,
## nothing moves the view: no key, no notch of the wheel, no click on the rail.
func test_nothing_moves_the_view_under_a_window_the_pause_menu_or_a_glide() -> void:
	_walk(3)
	await _open()

	_screen.satchel().open()
	_try_every_look()
	assert_eq(_screen.scroll_row(), 4.0, "Under the Satchel.")
	_screen.satchel().close()

	_screen.run_pause.open()
	_try_every_look()
	assert_false(_screen.press_key(KEY_UP), "The Pause Menu has every key.")
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), 4.0, "Under the Pause Menu.")
	_screen.run_pause.close()

	assert_true(_screen.click_at(_screen.node_spot(_run.stage_visit.choices()[0])))
	_try_every_look()
	assert_false(_screen.is_looking(), "While the Hero glides.")


func test_nothing_moves_the_view_under_the_troves_window() -> void:
	TroveWindow.walk_to_a_trove(_run)
	assert_true(_run.stage_visit.must_take(), "Run Seed 7 leads to a Trove.")
	await _open()
	assert_true(_screen.trove().is_open())
	var row: float = _screen.scroll_row()

	_try_every_look()

	assert_eq(_screen.scroll_row(), row)
	assert_false(_screen.is_looking())


func _try_every_look() -> void:
	_screen.look_ahead()
	_screen.look_back()
	_screen.look_back()
	_screen.wheel(1.0)
	_screen.look_at_row(StageMap.ROWS)
	_screen.advance(1.0)


## LA7: real input, through Godot's pipeline: the keys bound to Look ahead and Look back, a
## notch of the wheel over the map, a click on the rail and a click on the return button.
func test_real_keys_wheel_notches_and_clicks_move_the_view() -> void:
	_walk(3)
	var viewport: SubViewport = await _open_in_a_viewport()
	var map: Vector2 = StageMapLayout.SCREEN / 2.0

	_key(viewport, KEY_UP)
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), 5.0, "Up looks ahead.")
	_key(viewport, KEY_DOWN)
	_key(viewport, KEY_DOWN)
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), 3.0, "Down looks back.")

	_click(viewport, MOUSE_BUTTON_WHEEL_UP, map)
	_click(viewport, MOUSE_BUTTON_WHEEL_UP, map)
	_click(viewport, MOUSE_BUTTON_WHEEL_UP, map)
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), 6.0, "A notch of the wheel up looks a row ahead.")
	_click(viewport, MOUSE_BUTTON_WHEEL_DOWN, map)
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), 5.0, "A notch down looks a row back.")

	_click(viewport, MOUSE_BUTTON_LEFT, _screen.stage_rail().row_spot(2))
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), 2.0, "A click on the rail's second row.")

	var button: Button = _screen.stage_rail().return_button()
	_click(viewport, MOUSE_BUTTON_LEFT, button.get_global_rect().get_center())
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), 4.0, "The return button.")
	assert_false(_screen.is_looking())
	await wait_process_frames(2)


func test_a_rebound_look_key_moves_the_view_and_its_old_key_no_longer_does() -> void:
	var viewport: SubViewport = await _open_in_a_viewport()
	_screen.key_bindings().bind(KeyBindings.Action.LOOK_AHEAD, KEY_W)

	_key(viewport, KEY_UP)
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), 1.0, "Up no longer looks ahead.")
	_key(viewport, KEY_W)
	_screen.advance(1.0)
	assert_eq(_screen.scroll_row(), 2.0)
