extends GutTest
## Building a Deck with the mouse: dragging cards into, between and out of the columns,
## double-clicking them in and out, and the basic land and Sort buttons.

const Fixture: GDScript = preload("res://tests/ui/deckbuilder/support/deckbuilder_fixture.gd")
const OUTSIDE: Vector2 = Vector2(170, 900)

var _sample: Run
var _screen: DeckbuilderScreen
var _deck: WorkingDeck


func before_each() -> void:
	_sample = DeckbuilderSample.make()
	_screen = DeckbuilderScreen.new()
	_screen.starts_itself = false
	add_child_autofree(_screen)
	_screen.size = Vector2(1920, 1080)
	_screen.begin(_sample, _sample.deckbox.active())
	_deck = _screen.working_deck()
	await wait_process_frames(2)


func after_each() -> void:
	await wait_process_frames(2)


func test_the_card_at_a_point_is_the_one_whose_face_is_on_top_there() -> void:
	var column: Array[DeckbuilderCard] = _deck.cards_in(1)

	assert_eq(_screen.card_at(_strip_of(column[0])), column[0])
	assert_eq(_screen.card_at(_strip_of(column[2])), column[2])
	assert_eq(_screen.card_at(_middle_of_last(1)), column[-1], "The last card of a column shows in full.")
	assert_eq(_screen.card_at(_in_collection(_spare("Savannah Lions"))), _spare("Savannah Lions"))
	assert_null(_screen.card_at(OUTSIDE))


func test_dragging_a_collection_card_onto_a_column_adds_it_there() -> void:
	var lions: DeckbuilderCard = _spare("Savannah Lions")

	_drag(_in_collection(lions), _column_point(2))

	assert_eq(_deck.column_of(lions), 2, "It stays where it was dropped, not where its cost says.")
	assert_not_null(_screen.column_face(lions))
	assert_eq(_screen.count_label().text, "41 / 40 cards")
	assert_eq(_screen.collection_face(lions).modulate.a, DeckbuilderScreen.IN_DECK_DIM)
	assert_null(_screen.held_face())


func test_a_card_is_not_picked_up_until_the_cursor_has_moved_a_little() -> void:
	var from: Vector2 = _in_collection(_spare("Savannah Lions"))
	_screen.press_at(from)

	_screen.drag_to(from + Vector2(3, 0))
	assert_null(_screen.held_face())

	_screen.drag_to(from + Vector2(30, 0))
	assert_not_null(_screen.held_face())
	assert_almost_eq(_screen.held_face().get_global_rect().get_center(), from, Vector2(0.01, 0.01),
			"It starts where it lay and does not jump to the cursor.")
	_screen._process(0.02)
	var on_the_way: float = _screen.held_face().get_global_rect().get_center().x
	assert_between(on_the_way, from.x + 1.0, from.x + 29.0, "It glides to the cursor.")
	_screen._process(1.0)
	assert_almost_eq(_screen.held_face().get_global_rect().get_center(), from + Vector2(30, 0), Vector2(0.01, 0.01))
	assert_eq(_screen.collection_face(_spare("Savannah Lions")).modulate.a, DeckbuilderScreen.LIFTED_DIM)

	_screen.release_at(from + Vector2(30, 0))
	assert_false(_deck.contains(_spare("Savannah Lions")), "Dropped back on the Collection, it is not added.")
	assert_eq(_screen.collection_face(_spare("Savannah Lions")).modulate.a, 1.0)


func test_dragging_between_columns_moves_the_card_and_keeps_its_face() -> void:
	var bolt: DeckbuilderCard = _deck.cards_in(1)[0]
	var face: CardFace = _screen.column_face(bolt)

	_drag(_strip_of(bolt), _column_point(5))

	assert_eq(_deck.column_of(bolt), 5)
	assert_eq(_screen.column_face(bolt), face, "The face is moved, not rebuilt.")
	assert_eq(_deck.size(), 40)
	assert_true(_screen.layout().column(5).has_point(face.global_position + Vector2(2, 2)))


func test_dragging_a_deck_card_out_of_the_columns_removes_it() -> void:
	var bolt: DeckbuilderCard = _deck.cards_in(1)[0]

	_drag(_strip_of(bolt), OUTSIDE)

	assert_false(_deck.contains(bolt))
	assert_null(_screen.column_face(bolt))
	assert_eq(_screen.collection_face(bolt).modulate.a, 1.0, "It is no longer dimmed in the Collection.")
	assert_eq(_screen.count_label().text, "39 / 40 cards")
	assert_eq(_screen.count_label().get_theme_color("font_color"), DeckbuilderScreen.ILLEGAL)


func test_a_card_already_in_the_deck_cannot_be_dragged_from_the_collection() -> void:
	var bolt: DeckbuilderCard = _deck.cards_in(1)[0]
	_screen.filter_bar().search_box().text = "bolt"
	_screen.filter_bar().search_box().text_changed.emit("bolt")

	_drag(_in_collection(bolt), _column_point(6))

	assert_eq(_deck.column_of(bolt), 1)


func test_double_clicking_a_collection_card_adds_it_to_its_own_column() -> void:
	var lions: DeckbuilderCard = _spare("Savannah Lions")

	_screen.double_click_at(_in_collection(lions))

	assert_eq(_deck.column_of(lions), 1)


func test_double_clicking_a_deck_card_removes_it() -> void:
	var bolt: DeckbuilderCard = _deck.cards_in(1)[0]

	_screen.double_click_at(_strip_of(bolt))

	assert_false(_deck.contains(bolt))


func test_double_clicking_a_dimmed_collection_card_takes_it_out_of_the_deck() -> void:
	var lions: DeckbuilderCard = _spare("Savannah Lions")
	_screen.double_click_at(_in_collection(lions))

	_screen.double_click_at(_in_collection(lions))

	assert_false(_deck.contains(lions))


func test_each_basic_land_button_shows_how_many_are_in_the_deck() -> void:
	assert_eq(_screen.land_count_label("Forest").text, "9")
	assert_eq(_screen.land_count_label("Mountain").text, "8")
	assert_eq(_screen.land_count_label("Island").text, "0")

	_screen.land_button("Island").pressed.emit()
	assert_eq(_screen.land_count_label("Island").text, "1")

	_screen.double_click_at(_strip_of(_deck.cards_in(WorkingDeck.LANDS_COLUMN)[0]))
	assert_eq(_screen.land_count_label("Forest").text, "8", "A Forest was taken out.")
	await wait_process_frames(2)


func test_the_mouse_wheel_scrolls_a_column_and_never_the_strip_sideways() -> void:
	# A screen of its own in a viewport that takes input, which the wheel goes through.
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(1920, 1080)
	viewport.gui_disable_input = false
	add_child_autofree(viewport)
	_screen = DeckbuilderScreen.new()
	_screen.starts_itself = false
	viewport.add_child(_screen)
	_screen.set_deferred("size", Vector2(1920, 1080))
	await wait_process_frames(1)
	_screen.begin(_sample, _sample.deckbox.active())
	_screen.zoom_deck(1.6)
	await wait_process_frames(3)
	var places: DeckbuilderLayout = _screen.layout()
	assert_true(places.columns_overflow())
	var column: ScrollContainer = _screen.column_scroll(1)
	var header: Vector2 = places.column(1).position + Vector2(places.column(1).size.x / 2.0, 12.0)
	var empty_column: Vector2 = places.column(5).get_center()

	for button: MouseButton in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT]:
		for point: Vector2 in [header, empty_column]:
			for is_shifted: bool in [false, true]:
				_wheel(point, button, is_shifted)
	await wait_process_frames(2)
	assert_eq(_screen.deck_scroll().scroll_horizontal, 0, "Over a header or a column with nothing to scroll.")

	var inside: Vector2 = places.column(1).get_center()
	for turn: int in 3:
		_wheel(inside, MOUSE_BUTTON_WHEEL_DOWN, false)
	await wait_process_frames(2)
	assert_gt(column.scroll_vertical, 0, "The column under the cursor scrolls down.")
	for turn: int in 30:
		_wheel(inside, MOUSE_BUTTON_WHEEL_DOWN, false)
	await wait_process_frames(2)
	assert_eq(_screen.deck_scroll().scroll_horizontal, 0, "At its bottom, the strip still does not move.")
	assert_true(_screen.deck_scroll().get_h_scroll_bar().visible, "Its scroll bar still moves it.")


func test_a_glowing_card_can_leave_the_deck() -> void:
	var lions: DeckbuilderCard = _spare("Savannah Lions")
	_screen.double_click_at(_in_collection(lions))
	_screen._process(1.0)
	var strip: Vector2 = _strip_of(lions)
	_screen.drag_to(strip)
	_screen._process(1.0)

	# The face can be freed before the screen's next pass, on a frame with a physics step.
	_screen.set_process(false)
	_screen.double_click_at(strip)
	await wait_process_frames(3)
	_screen._process(0.02)

	assert_null(_screen.column_face(lions))
	assert_null(_screen.hovered_face(), "The face that glowed is gone.")


func test_the_zoom_slider_resizes_the_collection_cards() -> void:
	var lions: DeckbuilderCard = _spare("Savannah Lions")
	assert_almost_eq(_screen.zoom_slider().value, DeckbuilderLayout.COLLECTION_CARD_HEIGHT, 0.01)

	_screen.zoom_slider().value = 180.0
	assert_almost_eq(_screen.collection_face(lions).get_global_rect().size.y, 180.0, 0.01,
			"While the slider moves the faces are scaled.")
	assert_eq(_screen.layout().collection_columns(), 11)

	_screen.zoom_slider().drag_ended.emit(true)
	assert_almost_eq(_screen.collection_face(lions).size.y, 180.0, 0.01, "Let go, they are redrawn sharp.")
	assert_eq(_screen.collection_face(lions).scale, Vector2.ONE)
	assert_eq(_screen.card_at(_in_collection(lions)), lions)
	await wait_process_frames(2)


func test_a_basic_land_button_adds_one_land_and_it_leaves_like_any_card() -> void:
	_screen.land_button("Swamp").pressed.emit()

	var lands: Array[DeckbuilderCard] = _deck.cards_in(WorkingDeck.LANDS_COLUMN)
	var swamp: DeckbuilderCard = lands[-1]
	assert_eq(DeckbuilderLooks.look_of(swamp).name, "Swamp")
	assert_eq(lands.size(), 18)
	assert_not_null(_screen.column_face(swamp))
	assert_eq(_screen.count_label().text, "41 / 40 cards")
	await wait_process_frames(2)

	_drag(_strip_of(lands[0]), OUTSIDE)

	assert_eq(_deck.cards_in(WorkingDeck.LANDS_COLUMN).size(), 17)


func test_real_mouse_events_drag_a_card() -> void:
	var lions: DeckbuilderCard = _spare("Savannah Lions")
	var from: Vector2 = _in_collection(lions)

	_screen._input(_button_event(from, true))
	_screen._input(_motion_event(_column_point(3)))
	_screen._input(_button_event(_column_point(3), false))

	assert_eq(_deck.column_of(lions), 3)

	_screen._input(_button_event(from, true, true))

	assert_false(_deck.contains(lions), "A double-click takes it out again.")


func _drag(from: Vector2, to: Vector2) -> void:
	_screen.press_at(from)
	_screen.drag_to(to)
	_screen.release_at(to)


## A point on the name strip of a Deck card, which shows even under the cards after it.
func _strip_of(card: DeckbuilderCard) -> Vector2:
	return _screen.column_face(card).global_position + Vector2(40, 8)


func _middle_of_last(column: int) -> Vector2:
	return _screen.column_face(_deck.cards_in(column)[-1]).get_global_rect().get_center()


## Where [param card] shows in the Collection pane, scrolled into view first.
func _in_collection(card: DeckbuilderCard) -> Vector2:
	return Fixture.scroll_to(_screen, card).get_global_rect().get_center()


## A point low in [param column], under its cards.
func _column_point(column: int) -> Vector2:
	var place: Rect2 = _screen.layout().column(column)
	return Vector2(place.get_center().x, place.end.y - 20.0)


## A plain copy of the card named [param card_name] that is not in the Deck.
func _spare(card_name: String) -> DeckbuilderCard:
	for card: DeckbuilderCard in _sample.collection.cards():
		if card.run_card.base.name == card_name and card.mods.is_empty():
			return card
	return null


func _button_event(point: Vector2, is_pressed: bool, is_double: bool = false) -> InputEventMouseButton:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = is_pressed
	event.double_click = is_double
	event.position = point
	return event


## Turns the mouse wheel once at [param point], through the viewport as a real mouse does.
func _wheel(point: Vector2, button: MouseButton, is_shifted: bool) -> void:
	for is_pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = button
		event.pressed = is_pressed
		event.shift_pressed = is_shifted
		event.factor = 1.0
		event.position = point
		event.global_position = point
		_screen.get_viewport().push_input(event)


func _motion_event(point: Vector2) -> InputEventMouseMotion:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = point
	return event
