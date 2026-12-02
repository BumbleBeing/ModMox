extends GutTest
## The cards of the opening-hand overlay move: a hand is dealt from the library, a card put
## down goes back to it, the card under the cursor rises, and when the pregame ends the
## hand flies down to its strip.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const DefaultAnswerAgent := preload("res://addons/modmox_rules/tests/support/default_answer_agent.gd")
const HERO: int = MmEncounterSetup.HERO_PLAYER_ID
const SCREEN: Vector2 = Vector2(1920, 1080)
const SECONDS: float = 0.3
const GAP: float = 0.06
const FRAME: float = 0.01
const NEAR: float = 1.0

var _presenter: EncounterPresenter
var _screen: EncounterScreen
var _overlay: OpeningHandOverlay


func after_each() -> void:
	await wait_process_frames(2)


func test_while_cards_are_in_the_air_the_cursor_is_on_none_and_a_click_chooses_none() -> void:
	_open()
	_press("Mulligan")
	_wait(2.0)
	_press("Keep 6")
	var ids: Array[int] = _overlay.shown_ids()
	_overlay.hover_at(_overlay.center_of(ids[4]))
	assert_eq(_overlay.hovered_id(), ids[4], "At rest a card answers to the cursor.")

	_overlay.click_at(_overlay.center_of(ids[4]))
	_screen.undo_button().pressed.emit()
	assert_true(_overlay.motion().is_moving(), "The card taken back is on its way home.")
	_overlay.hover_at(_overlay.center_of(ids[1]))

	assert_eq(_overlay.hovered_id(), OpeningHandOverlay.NONE, "No card is under the cursor,")
	assert_null(BorderEffects.glow_color(_overlay.face_of(ids[1])) if not _overlay.can_go_down(ids[1]) else null)
	_overlay.click_at(_overlay.center_of(ids[1]))
	assert_true(_overlay.shown_ids().has(ids[1]), "and a click puts none down.")
	assert_not_null(_overlay.button("Confirm"), "The buttons are still there to press.")
	_wait(SECONDS + 0.05)
	_overlay.hover_at(_overlay.center_of(ids[1]))
	assert_eq(_overlay.hovered_id(), ids[1], "Once everything has landed the cursor finds a card again.")
	_overlay.click_at(_overlay.center_of(ids[1]))
	assert_false(_overlay.shown_ids().has(ids[1]))


func test_the_buttons_can_be_pressed_while_the_cards_are_still_dealt() -> void:
	_open()
	_wait(0.05)

	_press("Keep 7")

	assert_gt(_presenter.snapshot().view.game_turn, 0, "The Hero is never made to wait (A410).")


func test_the_card_under_the_cursor_rises_and_grows_and_is_found_where_it_is_drawn() -> void:
	_open(0.0)
	var object_id: int = _overlay.shown_ids()[3]
	var face: CardFace = _overlay.face_of(object_id)
	var rest: Vector2 = face.position
	var above: Vector2 = face.position + Vector2(face.size.x / 2.0, -face.size.y * 0.05)
	assert_eq(_overlay.card_at(above), OpeningHandOverlay.NONE, "Just above the card there is nothing.")

	_overlay.hover_at(_overlay.center_of(object_id))
	assert_eq(_overlay.lift_of(object_id), 0.0, "It does not jump.")
	_overlay.ease_cards(0.5)
	assert_almost_eq(_overlay.lift_of(object_id), 0.5, 0.001)
	_overlay.ease_cards(1.0)

	assert_almost_eq(face.scale.x, 1.0 + OpeningHandOverlay.HOVER_GROW, 0.001)
	assert_almost_eq(rest.y - face.position.y, face.size.y * OpeningHandOverlay.HOVER_RISE, 0.5)
	assert_eq(_overlay.card_at(above), object_id, "Risen, it is found there.")
	assert_almost_eq(_overlay.face_of(_overlay.shown_ids()[1]).scale.x, 1.0, 0.001, "The rest stay as they were.")

	_overlay.stop_hovering()
	_overlay.ease_cards(1.0)

	assert_almost_eq(face.scale.x, 1.0, 0.001)
	assert_almost_eq(face.position, rest, Vector2(0.5, 0.5))


func test_when_the_first_turn_begins_the_hand_flies_down_to_its_strip() -> void:
	_open()
	_screen.face_motion().seconds = 0.2
	_wait(1.0)
	var ids: Array[int] = _overlay.shown_ids()

	_press("Keep 7")
	var scrim: ColorRect = _overlay.scrim()

	assert_gt(_presenter.snapshot().view.game_turn, 0)
	assert_true(_presenter.snapshot().decision is PriorityDecision, "The Hero is asked at once.")
	assert_true(_overlay.is_closing())
	assert_eq(_overlay.mouse_filter, Control.MOUSE_FILTER_IGNORE, "It takes no clicks meanwhile.")
	for object_id: int in ids:
		assert_true(_overlay.is_landing(object_id))
		assert_false(_screen.face_of(object_id).visible, "The strip shows no second copy of card %d." % object_id)
	_wait(SECONDS + 0.02)

	for object_id: int in ids:
		var strip: CardFace = _screen.face_of(object_id) as CardFace
		var flown: CardFace = _overlay.face_of(object_id)
		assert_almost_eq(_foot(object_id), strip.position + strip.pivot_offset, Vector2(2.0, 2.0), "Card %d has landed in its place." % object_id)
		assert_almost_eq(flown.scale.x * flown.size.y, strip.size.y, NEAR, "At the size of a card in hand.")
		assert_eq(flown.modulate.a, 1.0, "The cards do not fade.")
	await wait_seconds(0.12)
	assert_lt(scrim.modulate.a, 1.0, "The scrim fades around them.")
	await wait_seconds(0.3)

	assert_false(_overlay.visible)
	for object_id: int in ids:
		assert_false(_overlay.is_landing(object_id))
		assert_true(_screen.face_of(object_id).visible, "Now the strip has it.")


## Opens a screen through the pregame whose overlay moves its cards over [param seconds],
## stepped by _wait() alone.
func _open(seconds: float = SECONDS) -> void:
	_screen = EncounterScreen.new()
	_screen.starts_itself = false
	add_child_autofree(_screen)
	_screen.set_process(false)
	_screen.size = SCREEN
	_overlay = _screen.opening_overlay()
	_overlay.set_process(false)
	_overlay.motion().seconds = seconds
	_overlay.motion().gap_seconds = GAP if seconds > 0.0 else 0.0
	_presenter = EncounterPresenter.new(Scenario.setup(), DefaultAnswerAgent.new())
	_presenter.set_auto_passing(false)
	_screen.begin(_presenter)
	_presenter.wait_until_idle()


func _wait(seconds: float) -> void:
	for frame: int in roundi(seconds / FRAME):
		_overlay.advance(FRAME)
		_overlay.ease_cards(EncounterLayout.ease_weight(OpeningHandOverlay.EASE, FRAME))


func _press(text: String) -> void:
	assert_not_null(_overlay.button(text), "There is a button reading \"%s\"." % text)
	if _overlay.button(text) != null:
		_overlay.button(text).pressed.emit()
	_presenter.wait_until_idle()


## The middle of the bottom edge of the card of the row that is [param object_id], on the
## screen: the point it turns about.
func _foot(object_id: int) -> Vector2:
	var face: CardFace = _overlay.face_of(object_id)
	return _overlay.position + face.position + face.pivot_offset
