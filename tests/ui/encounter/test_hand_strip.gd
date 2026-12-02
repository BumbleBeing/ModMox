extends GutTest
## The Hand Strip (game glossary, 13j): the Hero's hand as the Encounter Screen draws it,
## driven here from a hand-built HandShow with no engine. What a card's click would do is
## handed to it; it says what the Hero did and plays nothing itself.

const ALPHA: String = "res://content/cards/alpha/%s.tres"
const SCREEN: Vector2 = Vector2(1920, 1080)
const FIELD: Vector2 = Vector2(1000, 500)
## Card Identities for the seven cards of the hand.
const CARDS: Array[int] = [101, 102, 103, 104, 105, 106, 107]
const PLAY_ANSWER: int = 7
const CAST_ANSWER: int = 8

var _regions: Dictionary[String, Rect2] = EncounterLayout.regions(SCREEN)
var _strip: HandStrip
var _drag_layer: Control


func before_each() -> void:
	_strip = HandStrip.new()
	_strip.size = SCREEN
	add_child_autofree(_strip)
	_drag_layer = Control.new()
	_drag_layer.size = SCREEN
	_drag_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child_autofree(_drag_layer)
	_strip.setup(_drag_layer)


func after_each() -> void:
	# What a redraw replaced is freed at the end of the frame.
	await wait_process_frames(2)


# --- Drawing the hand ---


func test_a_card_new_to_the_hand_joins_at_the_right_and_the_hand_closes_up_when_one_leaves() -> void:
	_strip.show_hand(_seven())
	_strip.show_hand(_hand_of([108, 101, 102, 103, 104, 105, 106, 107]))
	assert_eq(_strip.order(), [101, 102, 103, 104, 105, 106, 107, 108] as Array[int])

	_strip.show_hand(_hand_of([101, 102, 104, 105, 106, 107, 108]))
	assert_eq(_strip.order(), [101, 102, 104, 105, 106, 107, 108] as Array[int])
	assert_null(_strip.face_of(103))


# --- Cards on their way in ---


func test_a_card_not_shown_yet_takes_no_press_and_is_under_no_cursor() -> void:
	var hand: HandShow = _seven()
	hand.hidden = [CARDS[6]]
	_strip.show_hand(hand)
	var face: CardFace = _strip.face_of(CARDS[6])
	# Near its right edge, where no other card lies.
	var point: Vector2 = face.get_transform() * Vector2(face.size.x - 12.0, 40.0)

	assert_eq(_strip.card_under(point), DragCard.NONE)
	assert_false(_strip.press(point, false))


# --- What the cursor is on ---


func test_the_card_under_the_cursor_is_the_one_drawn_there_and_a_risen_one_is_on_top() -> void:
	_strip.show_hand(_seven())
	var at: Vector2 = _on(CARDS[3])

	assert_eq(_strip.card_under(at), CARDS[3])
	assert_eq(_strip.card_under(FIELD), DragCard.NONE)
	_strip.face_of(CARDS[2]).z_index = 1
	var overlap: Vector2 = _strip.face_of(CARDS[3]).get_transform() * Vector2(6, 60)
	assert_eq(_strip.card_under(overlap), CARDS[2], "A raised card is drawn over the rest.")


# --- Pressing and clicking ---


func test_one_click_on_a_card_says_it_was_clicked_and_plays_nothing() -> void:
	_strip.show_hand(_seven())
	watch_signals(_strip)

	assert_true(_strip.press(_on(CARDS[0]), false), "The press landed on a card.")
	_strip.release(_on(CARDS[0]))

	assert_signal_emitted_with_parameters(_strip, "clicked", [CARDS[0]])
	assert_signal_not_emitted(_strip, "answered", "A371.")
	assert_false(_strip.is_pressing())
	assert_eq(_strip.held(), DragCard.NONE)


func test_a_press_off_the_hand_is_not_a_press_on_a_card_but_a_card_is_a_little_bigger_to_the_mouse() -> void:
	_strip.show_hand(_seven())
	var first: CardFace = _strip.face_of(CARDS[0])
	var rise: float = first.size.y * EncounterLayout.HAND_RISE

	assert_false(_strip.press(FIELD, false))
	assert_false(_strip.press(FIELD, true))
	assert_false(_strip.is_pressing())
	assert_true(_strip.press(first.position + Vector2(30, -5), false), "A card is a little bigger to the mouse than it looks.")
	_strip.cancel()
	assert_true(_strip.press(first.position + Vector2(30, -rise - 7.0), false), "Above it too, where it rises to under the cursor.")
	_strip.cancel()
	assert_false(_strip.press(first.position + Vector2(30, -rise - 9.0), false), "But no higher than it rises.")


func test_a_press_made_before_the_hand_has_caught_up_with_the_cursor_still_finds_the_card() -> void:
	_strip.show_hand(_seven())
	var face: CardFace = _strip.face_of(CARDS[6])
	var spread: Vector2 = EncounterLayout.hand_spread_within(EncounterLayout.hand_rest(7, _regions["hero_hand"], face.size), face.size, face.position + Vector2(face.size.x - 10.0, 30.0), _regions["hero_hand"])[6]

	assert_true(_strip.press(spread + Vector2(face.size.x - 12.0, 30.0), false), "The card counts where the cursor is sending it.")
	assert_eq(_strip.pressed(), CARDS[6])


func test_a_double_click_on_a_card_with_one_way_to_be_played_answers_at_once() -> void:
	_strip.show_hand(_seven())
	watch_signals(_strip)

	_strip.press(_on(CARDS[0]), true)

	assert_signal_emitted_with_parameters(_strip, "answered", [PLAY_ANSWER])
	assert_false(_strip.is_pressing(), "A double-click starts no drag.")


func test_a_double_click_on_a_card_with_several_ways_asks_for_the_option_menu_at_the_card() -> void:
	var hand: HandShow = _seven()
	hand.options[CARDS[1]] = [ClickOption.new(CAST_ANSWER, "Bears"), ClickOption.new(CAST_ANSWER + 1, "Bears, kicked")] as Array[ClickOption]
	_strip.show_hand(hand)
	watch_signals(_strip)
	var at: Vector2 = _on(CARDS[1])

	_strip.press(at, true)

	assert_signal_emitted(_strip, "menu_wanted")
	var asked: Array = get_signal_parameters(_strip, "menu_wanted")
	assert_eq((asked[0] as Array).size(), 2)
	assert_eq(asked[1], at)
	assert_signal_not_emitted(_strip, "answered")


func test_a_double_click_on_a_card_that_cannot_be_played_is_a_press_like_any_other() -> void:
	var hand: HandShow = _seven()
	hand.options.erase(CARDS[0])
	_strip.show_hand(hand)
	watch_signals(_strip)

	assert_true(_strip.press(_on(CARDS[0]), true))

	assert_signal_not_emitted(_strip, "answered")
	assert_signal_not_emitted(_strip, "menu_wanted")
	assert_true(_strip.is_pressing(), "A second try at a drag is not swallowed.")


# --- Dragging ---


func test_a_press_becomes_a_drag_after_three_pixels_and_lifts_the_cards_own_face() -> void:
	_strip.show_hand(_seven())
	var face: CardFace = _strip.face_of(CARDS[0])
	var at: Vector2 = _on(CARDS[0])
	var grabbed: Vector2 = at - face.position
	face.z_index = 1

	_strip.press(at, false)
	_strip.drag_to(at + Vector2(2, 0))
	assert_eq(_strip.held(), DragCard.NONE)
	assert_eq(face.get_parent(), _strip)
	_strip.drag_to(at + Vector2(0, -3))

	assert_eq(_strip.held(), CARDS[0])
	assert_eq(face.get_parent(), _drag_layer, "Nothing was rebuilt: its own face is lifted above the windows.")
	assert_eq(face.z_index, 0, "A card that had risen must not be drawn over the Option Menu.")
	assert_eq(face.rotation, 0.0, "Upright.")
	assert_eq(face.position, at + Vector2(0, -3) - grabbed, "Under the cursor as it was grabbed.")
	assert_false(_row().has(CARDS[0]), "It is out of the row.")
	assert_eq(_row().size(), 6)
	_strip.drag_to(Vector2(1200, 300))
	assert_eq(face.position, Vector2(1200, 300) - grabbed)


func test_a_card_let_go_over_the_strip_is_put_down_where_the_hand_made_room() -> void:
	_strip.show_hand(_seven())
	var size: Vector2 = _strip.face_of(CARDS[0]).size
	var seven: Array[Vector2] = EncounterLayout.hand_rest(7, _regions["hero_hand"], size)
	var face: CardFace = _strip.face_of(CARDS[5])
	watch_signals(_strip)
	_strip.press(_on(CARDS[5]), false)

	_strip.release(seven[1] + Vector2(size.x / 2.0, 60))

	var order: Array[int] = [CARDS[0], CARDS[5], CARDS[1], CARDS[2], CARDS[3], CARDS[4], CARDS[6]]
	assert_eq(_strip.order(), order)
	assert_eq(_row(), order)
	assert_eq(_strip.face_of(CARDS[5]), face, "The same face went back into the row.")
	assert_eq(face.get_parent(), _strip)
	assert_eq(face.get_index(), _strip.face_of(CARDS[0]).get_index() + 1, "Drawn over the card to its left")
	assert_eq(face.get_index(), _strip.face_of(CARDS[1]).get_index() - 1, "and under the one to its right.")
	assert_eq(_strip.held(), DragCard.NONE)
	assert_signal_not_emitted(_strip, "answered", "Rearranging answers nothing.")
	assert_signal_not_emitted(_strip, "clicked")
	_settle()
	assert_almost_eq(face.position, seven[1], Vector2(0.5, 0.5), "It eases into its place from where it was let go.")
	assert_almost_eq(face.rotation, EncounterLayout.fan_angle(1, 7), 0.001)
	_strip.show_hand(_seven())
	assert_eq(_strip.order(), order, "Showing the hand again keeps the Hero's order.")


func test_a_playable_card_let_go_above_the_strip_is_let_go_of_and_then_answers() -> void:
	_strip.show_hand(_seven())
	watch_signals(_strip)
	var held_when_answered: Array[int] = []
	_strip.answered.connect(func(_answer: int) -> void: held_when_answered.append(_strip.held()))

	_strip.press(_on(CARDS[0]), false)
	_strip.release(FIELD)

	assert_signal_emitted_with_parameters(_strip, "answered", [PLAY_ANSWER])
	assert_eq(held_when_answered, [DragCard.NONE] as Array[int], "The answer brings a redraw, accepted or refused, and nothing may stay held (A378).")

	_strip.press(_on(CARDS[1]), false)
	_strip.release(_regions["hero_graveyard"].get_center())
	assert_signal_emitted_with_parameters(_strip, "answered", [CAST_ANSWER], 1)


func test_a_card_that_cannot_be_played_goes_back_to_its_place_without_a_word() -> void:
	var hand: HandShow = _seven()
	hand.options.erase(CARDS[0])
	hand.glows.erase(CARDS[0])
	_strip.show_hand(hand)
	watch_signals(_strip)

	_strip.press(_on(CARDS[0]), false)
	_strip.drag_to(FIELD)
	assert_null(BorderEffects.glow_color(_strip.face_of(CARDS[0])), "It does not glow.")
	_strip.release(FIELD)

	assert_signal_not_emitted(_strip, "answered", "A380: silently.")
	assert_eq(_strip.order(), CARDS)
	assert_eq(_row(), CARDS)
	assert_eq(_strip.held(), DragCard.NONE)


func test_moving_over_the_left_panels_lets_go_of_the_card() -> void:
	_strip.show_hand(_seven())
	watch_signals(_strip)
	_strip.press(_on(CARDS[0]), false)
	_strip.drag_to(FIELD)

	_strip.drag_to(_regions["hero_panel"].get_center())

	assert_eq(_strip.held(), DragCard.NONE, "A371: before any release.")
	assert_eq(_row(), CARDS)
	_strip.release(_regions["hero_panel"].get_center())
	assert_signal_not_emitted(_strip, "answered")
	_strip.drag_to(FIELD)
	assert_eq(_strip.held(), DragCard.NONE, "The drag is over: moving on picks nothing up.")


func test_canceling_puts_a_held_card_back_and_lets_go_of_a_press() -> void:
	_strip.show_hand(_seven())
	_strip.press(_on(CARDS[2]), false)
	_strip.drag_to(FIELD)

	_strip.cancel()
	assert_eq(_strip.held(), DragCard.NONE)
	assert_eq(_row(), CARDS)
	assert_eq(_strip.face_of(CARDS[2]).get_parent(), _strip)

	_settle()
	_strip.press(_on(CARDS[2]), false)
	_strip.cancel()
	assert_false(_strip.is_pressing(), "A press that never became a drag is let go of too.")


func test_a_held_card_stays_held_while_the_hand_is_shown_again() -> void:
	_strip.show_hand(_seven())
	_strip.press(_on(CARDS[2]), false)
	_strip.drag_to(FIELD)
	var face: CardFace = _strip.face_of(CARDS[2])

	_strip.show_hand(_seven())

	assert_eq(_strip.held(), CARDS[2], "A380.")
	assert_eq(_strip.face_of(CARDS[2]), face)
	assert_eq(face.get_parent(), _drag_layer)


func test_a_held_card_that_leaves_the_hand_is_no_longer_held() -> void:
	_strip.show_hand(_seven())
	_strip.press(_on(CARDS[2]), false)
	_strip.drag_to(FIELD)

	_strip.show_hand(_hand_of([101, 102, 104, 105, 106, 107]))

	assert_eq(_strip.held(), DragCard.NONE)
	assert_eq(_drag_layer.get_child_count(), 0, "Nothing is left under the cursor.")


func test_a_card_with_several_ways_to_be_played_waits_where_it_was_let_go_for_the_option_menu() -> void:
	var hand: HandShow = _seven()
	hand.options[CARDS[1]] = [ClickOption.new(CAST_ANSWER, "Bears"), ClickOption.new(CAST_ANSWER + 1, "Bears, kicked")] as Array[ClickOption]
	_strip.show_hand(hand)
	var face: CardFace = _strip.face_of(CARDS[1])
	var grabbed: Vector2 = _on(CARDS[1]) - face.position
	watch_signals(_strip)
	_strip.press(_on(CARDS[1]), false)

	_strip.release(FIELD)

	assert_signal_emitted(_strip, "menu_wanted")
	assert_eq(get_signal_parameters(_strip, "menu_wanted")[1], FIELD, "A372: the menu opens where it was let go")
	assert_eq(_strip.held(), CARDS[1], "and the card waits there.")
	assert_eq(face.get_parent(), _drag_layer)
	_strip.drag_to(Vector2(200, 200))
	assert_eq(face.position, FIELD - grabbed, "A waiting card does not follow the cursor.")

	_strip.menu_closed()
	assert_eq(_strip.held(), DragCard.NONE, "The menu closed: the card goes back.")
	assert_eq(_row(), CARDS)


# --- Helpers ---


## Seven cards, each glowing green and played with one answer: a Forest with PLAY_ANSWER,
## and Grizzly Bears with CAST_ANSWER.
func _seven() -> HandShow:
	return _hand_of(CARDS)


func _hand_of(cards: Array[int], is_playable: bool = true) -> HandShow:
	var hand: HandShow = HandShow.new()
	hand.regions = _regions
	var forest: CardLook = CardLook.of_definition(load(ALPHA % "forest") as MmCardDefinition)
	var bears: CardLook = CardLook.of_definition(load(ALPHA % "grizzly_bears") as MmCardDefinition)
	for card_id: int in cards:
		var is_forest: bool = card_id % 2 == 1
		var options: Array[ClickOption] = []
		var glow: Array[Color] = []
		var held_glow: Array[Color] = []
		if is_playable:
			options.append(ClickOption.new(PLAY_ANSWER if is_forest else CAST_ANSWER, "Forest" if is_forest else "Grizzly Bears"))
			glow.append(_green())
			held_glow.append(DecisionClicks.bright_color_of(DecisionClicks.Kind.PLAY))
		hand.add(card_id, forest if is_forest else bears, options, glow, held_glow)
	return hand


func _green() -> Color:
	return DecisionClicks.color_of(DecisionClicks.Kind.PLAY)


## A point on the part of the card that no other card covers, where it is drawn.
func _on(card_id: int) -> Vector2:
	return _strip.face_of(card_id).get_transform() * _on_offset()


func _on_offset() -> Vector2:
	return Vector2(14, 40)


## The cards of the row, left to right, as their faces are ordered among the strip's children.
func _row() -> Array[int]:
	var row: Array[int] = []
	for card_id: int in _strip.order():
		var face: CardFace = _strip.face_of(card_id)
		if face != null and face.get_parent() == _strip:
			row.append(card_id)
	return row


## Lets the hand ease all the way to where it belongs, with the cursor at [param cursor].
func _settle(cursor: Vector2 = Vector2.ZERO) -> void:
	for frame: int in 120:
		_strip.frame(1.0 / 60.0, cursor)
