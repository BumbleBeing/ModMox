extends GutTest
## The opening-hand overlay on the Encounter Screen (13e-2): play or draw, keep or mulligan
## and putting cards on the bottom are all answered on it, over everything but the sidebar.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const DefaultAnswerAgent := preload("res://addons/modmox_rules/tests/support/default_answer_agent.gd")
const SlowAgent := preload("res://tests/ui/encounter/support/slow_agent.gd")
const MulliganAgent := preload("res://tests/ui/encounter/support/mulligan_agent.gd")
const Drive := preload("res://tests/ui/encounter/support/drive.gd")
const Rule := MmEncounterSetup.StartingPlayerRule
const HERO: int = MmEncounterSetup.HERO_PLAYER_ID
const VILLAIN: int = MmEncounterSetup.VILLAIN_PLAYER_ID
const SCREEN: Vector2 = Vector2(1920, 1080)
const KEEP: int = KeepOrMulliganDecision.Choice.KEEP
const MULLIGAN: int = KeepOrMulliganDecision.Choice.MULLIGAN
const GREEN: Color = Color("#7be36a")

var _presenter: EncounterPresenter
var _screen: EncounterScreen
var _overlay: OpeningHandOverlay


func after_each() -> void:
	await wait_process_frames(2)


func test_the_chooser_picks_play_or_draw_on_an_overlay_with_no_cards() -> void:
	_open(Scenario.setup(Rule.HERO_CHOOSES))

	assert_true(_overlay.is_open())
	assert_eq(_overlay.heading_text(), "You choose")
	assert_eq(_overlay.shown_ids(), [] as Array[int], "The hands are not dealt yet.")
	assert_eq(_overlay.button_texts(), ["Play first", "Draw first"] as Array[String])

	_press("Play first")

	assert_true(_presenter.snapshot().decision is KeepOrMulliganDecision)
	assert_eq(_overlay.under_heading_text(), "You play first")
	assert_eq(_overlay.shown_ids().size(), 7)


func test_keeping_seven_ends_the_pregame_and_the_hand_goes_to_its_strip() -> void:
	_open(Scenario.setup())

	_press("Keep 7")

	assert_gt(_presenter.snapshot().view.game_turn, 0)
	assert_false(_overlay.visible, "Nothing fades in a test (A369).")
	assert_eq(_overlay.shown_ids(), [] as Array[int])
	for card: MmObjectView in _presenter.snapshot().view.hand:
		assert_not_null(_screen.face_of(card.id))


func test_a_mulligan_shows_the_new_hand_and_counts_the_cards_it_cost() -> void:
	_open(Scenario.setup())
	var first: Array[int] = _overlay.shown_ids()

	_press("Mulligan")

	assert_true(_presenter.snapshot().decision is KeepOrMulliganDecision)
	assert_eq(_overlay.shown_ids().size(), 7)
	assert_ne(_overlay.shown_ids(), first)
	for index: int in 7:
		assert_eq(_card_id(_overlay.shown_ids()[index]), _screen.hand_strip().order()[index])
	assert_eq(_overlay.heading_text(), "Mulligans taken: 1")
	assert_eq(_overlay.button_texts(), ["Keep 6", "Mulligan"] as Array[String])


func test_keeping_a_hand_that_owes_a_card_asks_for_it_with_confirm_closed() -> void:
	_open(Scenario.setup())
	_press("Mulligan")

	_press("Keep 6")

	assert_true(_presenter.snapshot().decision is ChooseCardsToBottomDecision)
	assert_eq(_overlay.heading_text(), "Put 1 card on the bottom")
	assert_eq(_overlay.under_heading_text(), "You play first", "One card has no order to explain.")
	assert_eq(_overlay.button_texts(), ["Confirm"] as Array[String], "Keeping is final (A406).")
	assert_true(_overlay.button("Confirm").disabled)
	assert_eq(_overlay.shown_ids().size(), 7)
	for id: int in _overlay.shown_ids():
		assert_eq(BorderEffects.glow_color(_overlay.face_of(id)), GREEN)
		assert_true(_overlay.can_go_down(id))
	assert_true(_screen.undo_button().disabled, "Nothing to take back, and keeping cannot be undone.")


func test_a_clicked_card_leaves_the_row_and_undo_brings_it_back_to_its_place() -> void:
	_open(Scenario.setup())
	_press("Mulligan")
	_press("Keep 6")
	var before: Array[int] = _overlay.shown_ids()
	var chosen: int = before[2]

	_click_card(chosen)

	var after: Array[int] = before.duplicate()
	after.erase(chosen)
	assert_eq(_overlay.shown_ids(), after, "It vanishes and the row closes up.")
	assert_null(_overlay.face_of(chosen))
	assert_false(_overlay.can_go_down(chosen), "A card that has left the row takes no click.")
	assert_eq(_overlay.face_of(after[0]).position, EncounterLayout.opening_hand_cards(7, 6, Rect2(Vector2.ZERO, _overlay.size))[0].position)
	assert_false(_overlay.button("Confirm").disabled)
	assert_false(_screen.undo_button().disabled)
	_overlay.stop_hovering()
	for id: int in after:
		assert_false(_overlay.can_go_down(id), "Enough are down: a click does nothing.")
		assert_null(BorderEffects.glow_color(_overlay.face_of(id)))
	_click_card(after[0])
	assert_eq(_overlay.shown_ids(), after)
	_overlay.stop_hovering()
	assert_true(_presenter.snapshot().decision is ChooseCardsToBottomDecision, "Nothing is answered yet.")

	_screen.undo_button().pressed.emit()

	assert_eq(_overlay.shown_ids(), before)
	assert_true(_overlay.button("Confirm").disabled)
	assert_true(_screen.undo_button().disabled)
	_click_card(chosen)
	_screen.press_key(KEY_Z)
	assert_eq(_overlay.shown_ids(), before, "Z undoes too.")


func test_confirm_puts_the_clicked_cards_down_in_the_order_clicked() -> void:
	_open(Scenario.setup())
	_press("Mulligan")
	_press("Mulligan")
	_press("Keep 5")
	assert_eq(_overlay.heading_text(), "Put 2 cards on the bottom")
	assert_eq(_overlay.under_heading_text(), "The last card clicked -> bottom of library")
	var first: int = _overlay.shown_ids()[4]
	var second: int = _overlay.shown_ids()[0]
	var kept: Array[int] = []
	for id: int in _overlay.shown_ids():
		if id != first and id != second:
			kept.append(_card_id(id))

	_click_card(first)
	assert_true(_overlay.button("Confirm").disabled, "One more to go.")
	_click_card(second)
	assert_eq(_screen.card_picks().answer(), [first, second])
	_press("Confirm")

	assert_gt(_presenter.snapshot().view.game_turn, 0, "Both players have kept.")
	assert_false(_overlay.visible)
	assert_eq(_screen.hand_strip().order(), kept, "The five that stayed, in their order.")


func test_space_confirms_the_cards_put_down_once_there_are_enough() -> void:
	_open(Scenario.setup())
	_press("Mulligan")
	_press("Keep 6")

	_screen.press_key(KEY_SPACE)
	assert_true(_presenter.snapshot().decision is ChooseCardsToBottomDecision, "None is down yet.")
	_click_card(_overlay.shown_ids()[0])
	_screen.press_key(KEY_SPACE)

	assert_gt(_presenter.snapshot().view.game_turn, 0)


func test_a_hand_mulliganed_to_nothing_is_kept_without_asking_and_all_put_down_in_order() -> void:
	var setup: MmEncounterSetup = Scenario.setup()
	setup.hero.opening_hand_size = 2
	_open(setup)

	_press("Mulligan")
	assert_eq(_overlay.button_texts(), ["Keep 1", "Mulligan"] as Array[String])
	_press("Mulligan")

	assert_true(_presenter.snapshot().decision is ChooseCardsToBottomDecision, "It is not asked to keep nothing.")
	assert_eq(_overlay.heading_text(), "Put 2 cards on the bottom")
	var ids: Array[int] = _overlay.shown_ids()
	_click_card(ids[1])
	_click_card(ids[0])
	assert_eq(_overlay.shown_ids(), [] as Array[int])
	_press("Confirm")
	assert_gt(_presenter.snapshot().view.game_turn, 0)
	assert_eq(_presenter.snapshot().view.hand.size(), 0)


func test_while_the_villain_decides_there_are_no_buttons_and_the_overlay_says_so() -> void:
	var agent: SlowAgent = SlowAgent.new()
	agent.delay_msec = 100
	_open(Scenario.setup(), agent)

	_press_without_waiting("Mulligan")

	assert_true(_presenter.snapshot().is_villain_thinking)
	assert_true(_overlay.is_open())
	assert_eq(_overlay.button_texts(), [] as Array[String])
	assert_eq(_overlay.villain_text(), "Villain is deciding…")
	assert_eq(_overlay.shown_ids().size(), 7, "The Hero's hand stays up.")
	_presenter.wait_until_idle()
	assert_eq(_overlay.villain_text(), "Villain has kept a 7 card hand")
	assert_eq(_overlay.button_texts(), ["Keep 6", "Mulligan"] as Array[String])


func test_a_button_answers_nothing_while_paused_and_nothing_once_the_pregame_is_over() -> void:
	_open(Scenario.setup())

	_screen.press_key(KEY_ESCAPE)
	_overlay.answered.emit(MULLIGAN)
	assert_eq(_presenter.snapshot().view.hand.size(), 7)
	assert_eq((_presenter.snapshot().decision as KeepOrMulliganDecision).mulligans_taken, 0, "Paused: no mulligan was taken.")
	_screen.press_key(KEY_ESCAPE)
	_press("Keep 7")
	assert_true(_presenter.snapshot().decision is PriorityDecision)
	var before: EncounterSnapshot = _presenter.snapshot()

	_overlay.answered.emit(0)
	_overlay.confirmed.emit()
	_overlay.card_clicked.emit(_presenter.snapshot().view.hand[0].id)

	assert_eq(_presenter.snapshot(), before, "A stray press from a frame that is gone answers nothing at priority.")
	assert_eq(_screen.info_panel().error_text(), "")


func test_a_card_is_found_where_it_is_drawn_turned_as_it_is() -> void:
	_open(Scenario.setup())
	var ids: Array[int] = _overlay.shown_ids()
	var last: CardFace = _overlay.face_of(ids[6])
	# The top right corner of the rightmost card swings out past where it would stand upright.
	var swung: Vector2 = last.get_transform() * Vector2(last.size.x - 4.0, 4.0)
	var upright_corner: Vector2 = last.position + Vector2(last.size.x - 4.0, 4.0)

	assert_gt(swung.x, last.position.x + last.size.x, "Outside the card's own unturned box.")
	assert_eq(_overlay.card_at(swung), ids[6])
	assert_eq(_overlay.card_at(upright_corner), OpeningHandOverlay.NONE, "And where that corner would be if it stood upright, there is nothing.")
	assert_eq(_overlay.card_at(Vector2(5, 5)), OpeningHandOverlay.NONE)
	for id: int in ids:
		assert_eq(_overlay.card_at(_overlay.center_of(id)), id)


func test_where_two_cards_overlap_the_one_on_top_is_found_unless_the_other_is_already_under_the_cursor() -> void:
	_open(Scenario.setup())
	var ids: Array[int] = _overlay.shown_ids()
	var left: CardFace = _overlay.face_of(ids[2])
	var right: CardFace = _overlay.face_of(ids[3])
	# Just inside the left card's bottom right corner, which the card to its right covers.
	var shared: Vector2 = left.get_transform() * Vector2(left.size.x - 3.0, left.size.y - 12.0)
	assert_true(Rect2(Vector2.ZERO, right.size).has_point(right.get_transform().affine_inverse() * shared), "Both cards are there.")

	_overlay.hover_at(shared)
	assert_eq(_overlay.hovered_id(), ids[3], "Coming from nowhere, it is the one drawn on top.")

	_overlay.hover_at(_overlay.center_of(ids[2]))
	_overlay.hover_at(shared)
	assert_eq(_overlay.hovered_id(), ids[2], "Coming from the left card, which is in front while the cursor is on it, it stays that one.")


func test_an_overlay_is_hidden_and_stops_the_mouse_from_the_moment_it_is_made() -> void:
	var fresh: OpeningHandOverlay = OpeningHandOverlay.new()
	add_child_autofree(fresh)

	assert_false(fresh.visible)
	assert_false(fresh.is_open())
	assert_eq(fresh.mouse_filter, Control.MOUSE_FILTER_STOP)
	assert_null(fresh.scrim())
	fresh.close(0.05)
	assert_false(fresh.is_closing(), "There is nothing to fade away.")
	assert_eq(fresh.heading_text(), "")


func test_the_buttons_stand_side_by_side_about_the_middle_and_say_what_they_do() -> void:
	_open(Scenario.setup(Rule.HERO_CHOOSES))
	var inside: Rect2 = Rect2(Vector2.ZERO, _overlay.size)
	var size: Vector2 = EncounterLayout.OPENING_BUTTON
	var middle: float = inside.get_center().x

	var play: Button = _overlay.button("Play first")
	var draw: Button = _overlay.button("Draw first")
	var plate_height: float = _overlay.heading_plate().size.y
	var choice_row: Rect2 = EncounterLayout.opening_hand_choice(inside, plate_height)["buttons"]
	assert_eq(play.text, "Play first")
	assert_eq(draw.text, "Draw first")
	assert_almost_eq(play.size, size, Vector2(0.01, 0.01))
	assert_almost_eq(draw.size, size, Vector2(0.01, 0.01))
	assert_almost_eq(play.position, Vector2(middle - size.x - 12.0, choice_row.position.y), Vector2(0.01, 0.01))
	assert_almost_eq(draw.position, Vector2(middle + 12.0, choice_row.position.y), Vector2(0.01, 0.01))
	assert_eq(play.focus_mode, Control.FOCUS_NONE, "Space must pass, never press a button.")
	assert_eq(play.get_parent(), _overlay)

	_press("Play first")
	_press("Mulligan")
	var keep_row: Rect2 = EncounterLayout.opening_hand(7, inside)["buttons"]
	assert_eq(_overlay.button("Keep 6").text, "Keep 6")
	assert_almost_eq(_overlay.button("Keep 6").position, Vector2(middle - size.x - 12.0, keep_row.position.y), Vector2(0.01, 0.01))
	assert_almost_eq(_overlay.button("Mulligan").position, Vector2(middle + 12.0, keep_row.position.y), Vector2(0.01, 0.01))
	_press("Keep 6")
	var confirm: Button = _overlay.button("Confirm")
	assert_almost_eq(confirm.size, size, Vector2(0.01, 0.01))
	assert_almost_eq(confirm.get_rect().get_center(), keep_row.get_center(), Vector2(0.01, 0.01), "Alone, it is in the middle.")


func test_a_redraw_frees_the_frame_it_replaces_and_closing_leaves_nothing_behind() -> void:
	_open(Scenario.setup())
	var old_face: CardFace = _overlay.face_of(_overlay.shown_ids()[0])
	var old_heading: Label = _overlay.heading_label()

	_screen._redraw()
	await wait_process_frames(2)

	assert_false(is_instance_valid(old_face), "Freed, not left as an orphan.")
	assert_false(is_instance_valid(old_heading))
	_press("Keep 7")
	assert_false(_overlay.visible)
	assert_null(_overlay.row())
	assert_null(_overlay.heading_label())
	assert_null(_overlay.under_heading_label())
	assert_null(_overlay.villain_label())
	assert_eq(_overlay.heading_text(), "")
	assert_eq(_overlay.under_heading_text(), "")
	assert_eq(_overlay.villain_text(), "")
	assert_eq(_overlay.button_texts(), [] as Array[String])
	assert_eq(_overlay.get_child_count(), 0)


func test_while_it_fades_out_nothing_on_it_takes_the_mouse_and_then_it_is_empty() -> void:
	_open(Scenario.setup(), DefaultAnswerAgent.new(), null, 0.1)
	_press("Mulligan")
	_press("Keep 6")
	_click_card(_overlay.shown_ids()[0])
	var left: CardFace = _overlay.face_of(_overlay.shown_ids()[1])
	var confirm: Button = _overlay.button("Confirm")

	_press("Confirm")

	assert_true(_overlay.is_closing())
	assert_eq(confirm.mouse_filter, Control.MOUSE_FILTER_IGNORE, "A click meant for the board must not land on a fading button.")
	_overlay.hover_at(_overlay.center_of(_overlay.shown_ids()[1]))
	assert_eq(_overlay.hovered_id(), OpeningHandOverlay.NONE, "Nor does a fading card answer to the cursor.")
	assert_null(BorderEffects.glow_color(left))
	assert_eq(_overlay.modulate.a, 1.0, "It starts whole.")
	await wait_seconds(0.05)
	assert_lt(_overlay.modulate.a, 1.0, "And fades.")
	assert_gt(_overlay.modulate.a, 0.0)
	assert_true(_overlay.visible)
	await wait_seconds(0.12)
	assert_false(_overlay.visible)
	assert_false(_overlay.is_closing(), "Done.")
	assert_null(_overlay.row())
	assert_eq(_overlay.get_child_count(), 0)


func test_an_overlay_shown_again_while_it_fades_out_is_whole_and_stays() -> void:
	_open(Scenario.setup(), DefaultAnswerAgent.new(), null, 0.1)
	var asked: EncounterSnapshot = _presenter.snapshot()
	var area: Rect2 = Rect2(_overlay.position, _overlay.size)
	await wait_seconds(0.15)
	_press("Keep 7")
	assert_true(_overlay.is_closing())
	await wait_seconds(0.03)
	var again: OpeningHand = OpeningHand.new()
	again.read(asked)

	_overlay.show_frame(again, asked, CardPicks.new(), _screen.hand_strip().order(), area)

	assert_true(_overlay.is_open())
	assert_false(_overlay.is_closing())
	assert_eq(_overlay.mouse_filter, Control.MOUSE_FILTER_STOP)
	assert_eq(_overlay.modulate.a, 1.0)
	await wait_seconds(0.15)
	assert_true(_overlay.visible, "The fade that was under way was stopped.")
	assert_eq(_overlay.modulate.a, 1.0)
	assert_eq(_overlay.button_texts(), ["Keep 7", "Mulligan"] as Array[String])
	_overlay.close(0.0)


func test_real_clicks_reach_the_overlays_buttons_and_cards_with_the_cursor_resting_on_them() -> void:
	# The first build of the hover glow raised an error on every real click: taking a card
	# from under the cursor told it the cursor had left while it was being removed.
	var window: SubViewport = SubViewport.new()
	window.size = Vector2i(SCREEN)
	add_child_autofree(window)
	_open(Scenario.setup(), DefaultAnswerAgent.new(), window)

	await _real_click(window, _center(_overlay.button("Mulligan")))
	_presenter.wait_until_idle()
	assert_eq(_overlay.heading_text(), "Mulligans taken: 1")
	await _real_click(window, _center(_overlay.button("Mulligan")))
	_presenter.wait_until_idle()
	await _real_click(window, _center(_overlay.button("Keep 5")))
	_presenter.wait_until_idle()
	assert_true(_presenter.snapshot().decision is ChooseCardsToBottomDecision)

	# Only the left button going down puts a card down: not the right one, and not a release.
	var first: Vector2 = _overlay.position + _overlay.center_of(_overlay.shown_ids()[0])
	window.push_input(Drive.motion(first))
	await wait_process_frames(2)
	for is_down: bool in [true, false]:
		var other: InputEventMouseButton = InputEventMouseButton.new()
		other.button_index = MOUSE_BUTTON_RIGHT
		other.pressed = is_down
		other.position = first
		other.global_position = first
		window.push_input(other)
	assert_eq(_screen.card_picks().picked().size(), 0, "A right-click is left free for the inspector.")
	var down: InputEventMouseButton = InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = first
	down.global_position = first
	window.push_input(down)
	assert_eq(_screen.card_picks().picked().size(), 1, "It goes down as the button does.")
	var up: InputEventMouseButton = down.duplicate() as InputEventMouseButton
	up.pressed = false
	window.push_input(up)
	assert_eq(_screen.card_picks().picked().size(), 1, "And letting go is not a second click.")
	_screen.undo()

	for click: int in 2:
		var id: int = _overlay.shown_ids()[0]
		var at: Vector2 = _overlay.position + _overlay.center_of(id)
		window.push_input(Drive.motion(at))
		await wait_process_frames(2)
		assert_eq(BorderEffects.glow_color(_overlay.face_of(id)), Color.WHITE, "The cursor is resting on it.")
		await _real_click(window, at)
		assert_eq(_screen.card_picks().picked().size(), click + 1)
	assert_eq(_overlay.shown_ids().size(), 5)
	await _real_click(window, _center(_overlay.button("Confirm")))
	_presenter.wait_until_idle()
	assert_gt(_presenter.snapshot().view.game_turn, 0)


func test_a_real_press_where_the_hand_would_be_reaches_nothing_under_the_overlay() -> void:
	var window: SubViewport = SubViewport.new()
	window.size = Vector2i(SCREEN)
	add_child_autofree(window)
	_open(Scenario.setup(), DefaultAnswerAgent.new(), window)
	var regions: Dictionary[String, Rect2] = EncounterLayout.regions(SCREEN)
	var before: EncounterSnapshot = _presenter.snapshot()

	await _real_click(window, regions["hero_hand"].get_center())
	await _real_click(window, regions["battlefield"].get_center() + Vector2(0, -300))

	assert_eq(_presenter.snapshot(), before)
	assert_false(_screen.hand_strip().is_pressing())
	assert_true(_screen._is_covered(regions["hero_hand"].get_center()))
	assert_false(_screen._is_covered(regions["hero_panel"].get_center()), "The sidebar is not under it.")


func test_a_real_click_on_the_emblems_button_opens_its_window_while_the_overlay_is_up() -> void:
	var window: SubViewport = SubViewport.new()
	window.size = Vector2i(SCREEN)
	add_child_autofree(window)
	var setup: MmEncounterSetup = Scenario.setup()
	setup.hero.emblems = [Scenario.vanilla("Boon")] as Array[MmCardDefinition]
	_open(setup, DefaultAnswerAgent.new(), window)
	assert_false(_screen.emblems_window(HERO).visible)

	await _real_click(window, _center(_screen.player_panel(HERO).emblems_button()))

	assert_true(_screen.emblems_window(HERO).visible)
	await _real_click(window, _center(_screen.emblems_window(HERO).close_button()))
	assert_false(_screen.emblems_window(HERO).visible, "And its window takes clicks over the scrim.")


func _open(setup: MmEncounterSetup, agent: MmAgent = DefaultAnswerAgent.new(), parent: Node = null, fade_seconds: float = 0.0) -> void:
	_screen = EncounterScreen.new()
	_screen.starts_itself = false
	if parent == null:
		add_child_autofree(_screen)
	else:
		parent.add_child(_screen)
	_screen.size = SCREEN
	_screen.face_motion().seconds = fade_seconds
	_presenter = EncounterPresenter.new(setup, agent)
	_presenter.set_auto_passing(false)
	_screen.begin(_presenter)
	_presenter.wait_until_idle()
	_overlay = _screen.opening_overlay()


func _press(text: String) -> void:
	_press_without_waiting(text)
	_presenter.wait_until_idle()


func _press_without_waiting(text: String) -> void:
	assert_not_null(_overlay.button(text), "There is a button reading \"%s\"." % text)
	if _overlay.button(text) != null:
		_overlay.button(text).pressed.emit()


## Clicks the middle of the card, as the mouse would: the overlay finds the card there.
func _click_card(object_id: int) -> void:
	if _overlay.face_of(object_id) != null:
		_overlay.click_at(_overlay.center_of(object_id))


func _card_id(object_id: int) -> int:
	for card: MmObjectView in _presenter.snapshot().view.hand:
		if card.id == object_id:
			return card.card_id
	return -1


func _center(control: Control) -> Vector2:
	return control.get_global_rect().get_center()


func _real_click(window: SubViewport, at: Vector2) -> void:
	window.push_input(Drive.motion(at))
	await wait_process_frames(2)
	for is_down: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = is_down
		click.position = at
		click.global_position = at
		window.push_input(click)
		await wait_process_frames(1)
