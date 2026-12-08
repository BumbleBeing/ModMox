extends GutTest
## The Selected cards (the roadmap's "Selecting several cards in the deckbuilder", MS1 to
## MS14): a left-click selects a card and a second lets it go, dragging any one of them
## carries them all, and a click on bare space or Escape lets them go. MS8, Escape before
## the Pause Menu, is in test_pause_menu_everywhere.gd, and MS12's Mod applied to a Selected
## card in test_deckbuilder_satchel.gd.

const Fixture: GDScript = preload("res://tests/ui/deckbuilder/support/deckbuilder_fixture.gd")
const NONE: Array[DeckbuilderCard] = []
## In the inspector, which is neither the Collection pane nor the deck strip.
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


## MS1: a left-click selects a card, in the Deck or in the Collection, and a second on it
## lets it go. A click moves nothing.
func test_a_left_click_selects_a_card_and_a_second_lets_it_go() -> void:
	var bolt: DeckbuilderCard = _in_deck("Lightning Bolt")
	var lions: DeckbuilderCard = _spare("Savannah Lions")

	_click(_strip_of(bolt))
	_click(_in_collection(lions))

	assert_eq(_screen.selected_cards(), [bolt, lions] as Array[DeckbuilderCard], "In the order they were selected.")
	assert_eq(_deck.column_of(bolt), 1)
	assert_false(_deck.contains(lions))
	assert_null(_screen.held_face())

	_click(_strip_of(bolt))

	assert_eq(_screen.selected_cards(), [lions] as Array[DeckbuilderCard])


## MS1: a press that becomes a drag selects nothing, wherever it is let go; one let go
## before the cursor has moved far enough to pick the card up is a click.
func test_a_press_that_becomes_a_drag_selects_nothing() -> void:
	var bolt: DeckbuilderCard = _in_deck("Lightning Bolt")
	var lions: DeckbuilderCard = _spare("Savannah Lions")

	_drag(_strip_of(bolt), _column_point(5))
	assert_eq(_deck.column_of(bolt), 5)
	assert_eq(_screen.selected_cards(), NONE)

	var from: Vector2 = _in_collection(lions)
	_screen.press_at(from)
	_screen.drag_to(from + Vector2(40, 0))
	_screen.drag_to(from)
	_screen.release_at(from)
	assert_eq(_screen.selected_cards(), NONE, "Brought back to where it was pressed, it was still a drag.")
	assert_false(_deck.contains(lions))

	_screen.press_at(from)
	_screen.drag_to(from + Vector2(DeckbuilderScreen.DRAG_START - 2.0, 0))
	_screen.release_at(from + Vector2(DeckbuilderScreen.DRAG_START - 2.0, 0))
	assert_eq(_screen.selected_cards(), [lions] as Array[DeckbuilderCard])


## MS2, MS4: dragging one of several Selected cards onto a column puts them all there,
## together where they are dropped and in the order they were selected: the Collection's
## join the Deck and the Deck's are moved. Once dropped, none is selected.
func test_dragging_one_selected_card_onto_a_column_puts_them_all_there_in_the_order_selected() -> void:
	var troll: DeckbuilderCard = _in_deck("Uthden Troll")
	var lions: DeckbuilderCard = _spare("Savannah Lions")
	var bolt: DeckbuilderCard = _in_deck("Lightning Bolt")
	var there: Array[DeckbuilderCard] = _deck.cards_in(2)
	_click(_strip_of(troll))
	_click(_in_collection(lions))
	_click(_strip_of(bolt))

	_screen.press_at(_strip_of(bolt))
	_screen.drag_to(_place_point(2, 1))
	assert_eq(_screen.held_cards(), [troll, lions, bolt] as Array[DeckbuilderCard])
	_screen.release_at(_place_point(2, 1))

	var wanted: Array[DeckbuilderCard] = [there[0], troll, lions, bolt]
	wanted.append_array(there.slice(1))
	assert_eq(_deck.cards_in(2), wanted)
	assert_eq(_deck.size(), 41)
	assert_eq(_screen.selected_cards(), NONE)
	assert_eq(_screen.held_cards(), NONE)


## MS2: the place they are dropped at is counted with them taken out, as one card's is.
func test_selected_cards_moved_within_their_own_column_land_at_the_place_counted_without_them() -> void:
	var cards: Array[DeckbuilderCard] = _deck.cards_in(1)
	_click(_strip_of(cards[2]))
	_click(_strip_of(cards[0]))

	_drag(_strip_of(cards[0]), _place_point(1, 3))

	var wanted: Array[DeckbuilderCard] = [cards[1], cards[3], cards[4], cards[2], cards[0]]
	wanted.append_array(cards.slice(5))
	assert_eq(_deck.cards_in(1), wanted)


## MS3, MS4: dropped outside the columns, every selected card in the Deck leaves it and the
## selected Collection cards stay out of it. Once dropped, none is selected.
func test_selected_cards_dropped_outside_the_columns_leave_the_deck() -> void:
	var bolt: DeckbuilderCard = _in_deck("Lightning Bolt")
	var troll: DeckbuilderCard = _in_deck("Uthden Troll")
	var forest: DeckbuilderCard = _deck.cards_in(WorkingDeck.LANDS_COLUMN)[0]
	var lions: DeckbuilderCard = _spare("Savannah Lions")
	for point: Vector2 in [_strip_of(bolt), _in_collection(lions), _strip_of(troll), _strip_of(forest)]:
		_click(point)

	_drag(_strip_of(troll), OUTSIDE)

	for card: DeckbuilderCard in [bolt, troll, forest, lions]:
		assert_false(_deck.contains(card), card.card_name())
	assert_eq(_deck.size(), 37)
	assert_eq(_screen.selected_cards(), NONE)


## MS3: and so they do when the card taken hold of is one of the Collection's.
func test_selected_cards_leave_the_deck_when_a_collection_card_is_dropped_outside_the_columns() -> void:
	var bolt: DeckbuilderCard = _in_deck("Lightning Bolt")
	var lions: DeckbuilderCard = _spare("Savannah Lions")
	_click(_strip_of(bolt))
	_click(_in_collection(lions))

	_drag(_in_collection(lions), _screen.collection_pane().get_global_rect().get_center())

	assert_false(_deck.contains(bolt))
	assert_false(_deck.contains(lions))
	assert_eq(_deck.size(), 39)
	assert_eq(_screen.selected_cards(), NONE)


## MS5: a card that is not selected is dragged alone, and the Selected cards stay selected.
func test_dragging_an_unselected_card_moves_only_it_and_the_rest_stay_selected() -> void:
	var bolt: DeckbuilderCard = _in_deck("Lightning Bolt")
	var troll: DeckbuilderCard = _in_deck("Uthden Troll")
	var giant: DeckbuilderCard = _in_deck("Hill Giant")
	_click(_strip_of(bolt))
	_click(_strip_of(troll))

	_screen.press_at(_strip_of(giant))
	_screen.drag_to(_column_point(5))
	assert_eq(_screen.held_cards(), [giant] as Array[DeckbuilderCard])
	_screen.release_at(_column_point(5))

	assert_eq(_deck.cards_in(5), [giant] as Array[DeckbuilderCard])
	assert_eq(_deck.column_of(bolt), 1)
	assert_eq(_deck.column_of(troll), 3)
	assert_eq(_screen.selected_cards(), [bolt, troll] as Array[DeckbuilderCard])


## MS6: a double-click moves only its own card, which it leaves unselected whether or not
## it was selected; the rest stay selected.
func test_a_double_click_moves_only_its_card_and_leaves_it_unselected() -> void:
	var bolt: DeckbuilderCard = _in_deck("Lightning Bolt")
	var troll: DeckbuilderCard = _in_deck("Uthden Troll")
	var giant: DeckbuilderCard = _in_deck("Hill Giant")
	var lions: DeckbuilderCard = _spare("Savannah Lions")
	_click(_strip_of(bolt))
	_click(_strip_of(troll))
	_click(_in_collection(lions))

	_double_click(_strip_of(troll))
	assert_false(_deck.contains(troll))
	assert_eq(_deck.size(), 39, "Only it left.")
	assert_eq(_screen.selected_cards(), [bolt, lions] as Array[DeckbuilderCard])

	_double_click(_in_collection(lions))
	assert_true(_deck.contains(lions))
	assert_eq(_deck.column_of(bolt), 1)
	assert_eq(_screen.selected_cards(), [bolt] as Array[DeckbuilderCard])

	_double_click(_strip_of(giant))
	assert_false(_deck.contains(giant))
	assert_eq(_screen.selected_cards(), [bolt] as Array[DeckbuilderCard],
			"One that was not selected is not left selected.")


## MS7: a left-click on bare space of the deck strip or the Collection pane lets them all go.
func test_a_click_on_bare_space_lets_them_all_go() -> void:
	var bolt: DeckbuilderCard = _in_deck("Lightning Bolt")
	var troll: DeckbuilderCard = _in_deck("Uthden Troll")
	_click(_strip_of(bolt))
	_click(_strip_of(troll))

	_click(_column_point(5))
	assert_eq(_screen.selected_cards(), NONE, "Under a column's cards.")

	_search("Savannah Lions")
	var bare: Vector2 = _screen.collection_pane().get_global_rect().get_center()
	assert_null(_screen.card_at(bare), "The three copies stand at the pane's left.")
	_click(_strip_of(bolt))
	_click(_strip_of(troll))
	_click(bare)
	assert_eq(_screen.selected_cards(), NONE, "Beside the Collection's cards.")


## MS7: a click anywhere else does not: on a land button or Sort, on the Divider, or outside
## the two panes.
func test_a_click_that_is_not_on_bare_space_of_the_panes_keeps_them() -> void:
	var bolt: DeckbuilderCard = _in_deck("Lightning Bolt")
	var troll: DeckbuilderCard = _in_deck("Uthden Troll")
	_click(_strip_of(bolt))
	_click(_strip_of(troll))

	_click(_screen.land_button("Island").get_global_rect().get_center())
	_click(_screen.sort_button().get_global_rect().get_center())
	_click(_screen.layout().divider().get_center())
	_click(OUTSIDE)

	assert_eq(_screen.selected_cards(), [bolt, troll] as Array[DeckbuilderCard])


## MS9: Escape while the Selected cards are held puts each back where it was, still selected,
## and the button let go afterwards drops nothing.
func test_escape_while_selected_cards_are_held_puts_each_back_still_selected() -> void:
	var bolt: DeckbuilderCard = _in_deck("Lightning Bolt")
	var troll: DeckbuilderCard = _in_deck("Uthden Troll")
	var lions: DeckbuilderCard = _spare("Savannah Lions")
	_click(_strip_of(bolt))
	_click(_strip_of(troll))
	_click(_in_collection(lions))
	var before: Array[DeckbuilderCard] = _deck.cards()
	_screen.press_at(_strip_of(troll))
	_screen.drag_to(_place_point(2, 0))
	assert_eq(_screen.held_cards(), [bolt, troll, lions] as Array[DeckbuilderCard])

	_screen._input(_escape())

	assert_eq(_screen.held_cards(), NONE)
	assert_null(_screen.held_face())
	_screen.release_at(_place_point(2, 0))
	assert_eq(_deck.cards(), before)
	assert_eq(_screen.selected_cards(), [bolt, troll, lions] as Array[DeckbuilderCard])


## MS9: and so it does for one card held alone, which was not selected and is not now.
func test_escape_while_one_card_is_held_alone_puts_it_back() -> void:
	var bolt: DeckbuilderCard = _in_deck("Lightning Bolt")
	var giant: DeckbuilderCard = _in_deck("Hill Giant")
	var lions: DeckbuilderCard = _spare("Savannah Lions")
	_click(_strip_of(bolt))
	var before: Array[DeckbuilderCard] = _deck.cards()

	for from: Vector2 in [_strip_of(giant), _in_collection(lions)]:
		_screen.press_at(from)
		_screen.drag_to(_place_point(2, 0))
		assert_not_null(_screen.held_face())
		_screen._input(_escape())
		assert_null(_screen.held_face())
		_screen.release_at(_place_point(2, 0))

	assert_eq(_deck.cards(), before)
	assert_eq(_screen.selected_cards(), [bolt] as Array[DeckbuilderCard])


## MS10: cards the Collection's filter hides stay selected and move with the rest.
func test_cards_the_filter_hides_stay_selected_and_move_with_the_rest() -> void:
	var lions: DeckbuilderCard = _spare("Savannah Lions")
	var angel: DeckbuilderCard = _spare("Serra Angel")
	_click(_in_collection(lions))

	_search("Serra Angel")
	assert_null(_screen.collection_face(lions), "The filter hides it.")
	assert_eq(_screen.selected_cards(), [lions] as Array[DeckbuilderCard])
	_click(_in_collection(angel))
	_drag(_in_collection(angel), _place_point(0, 0))

	assert_eq(_deck.cards_in(0), [lions, angel] as Array[DeckbuilderCard])
	assert_eq(_screen.selected_cards(), NONE)


## MS11: a click on a Deck card's dimmed face in the Collection selects the card, and a drag
## begun on that face picks nothing up, the other Selected cards neither.
func test_a_deck_cards_dimmed_collection_face_selects_it_and_cannot_be_dragged() -> void:
	var bolt: DeckbuilderCard = _in_deck("Lightning Bolt")
	var lions: DeckbuilderCard = _spare("Savannah Lions")
	_click(_in_collection(lions))

	_click(_in_collection(bolt))
	assert_eq(_screen.selected_cards(), [lions, bolt] as Array[DeckbuilderCard])

	_screen.press_at(_in_collection(bolt))
	_screen.drag_to(_column_point(5))
	assert_null(_screen.held_face())
	assert_eq(_screen.held_cards(), NONE)
	_screen.release_at(_column_point(5))

	assert_eq(_deck.column_of(bolt), 1)
	assert_false(_deck.contains(lions))
	assert_eq(_screen.selected_cards(), [lions, bolt] as Array[DeckbuilderCard])


## MS12: the Selected cards stay selected through a sort, a land button and a save.
func test_the_selected_cards_survive_a_sort_a_land_button_and_a_save() -> void:
	var bolt: DeckbuilderCard = _in_deck("Lightning Bolt")
	var lions: DeckbuilderCard = _spare("Savannah Lions")
	_drag(_strip_of(bolt), _column_point(5))
	_click(_strip_of(bolt))
	_click(_in_collection(lions))

	_screen.sort_button().pressed.emit()
	_screen.land_button("Forest").pressed.emit()
	_screen.save_button().pressed.emit()

	assert_eq(_deck.column_of(bolt), 1, "Sorted back to its own column.")
	assert_eq(_screen.notice(), "Saved to the Deckbox.")
	assert_eq(_screen.selected_cards(), [bolt, lions] as Array[DeckbuilderCard])


## MS12: a free basic land that leaves the Deck is gone, and no longer one of them.
func test_a_selected_free_basic_land_that_leaves_the_deck_is_no_longer_selected() -> void:
	var lands: Array[DeckbuilderCard] = _deck.cards_in(WorkingDeck.LANDS_COLUMN)
	var bolt: DeckbuilderCard = _in_deck("Lightning Bolt")
	_click(_strip_of(bolt))
	_click(_strip_of(lands[0]))
	_click(_strip_of(lands[1]))

	_double_click(_strip_of(lands[0]))
	assert_false(_deck.contains(lands[0]))
	assert_eq(_screen.selected_cards(), [bolt, lands[1]] as Array[DeckbuilderCard])

	_drag(_strip_of(lands[1]), OUTSIDE)
	assert_false(_deck.contains(lands[1]))
	assert_eq(_screen.selected_cards(), NONE)


## MS13: a right-click still pins, the Inspector holds the Pinned card whatever is selected,
## and one card can be both: neither changes the other.
func test_a_card_can_be_pinned_and_selected_and_neither_changes_the_other() -> void:
	var bolt: DeckbuilderCard = _in_deck("Lightning Bolt")
	var troll: DeckbuilderCard = _in_deck("Uthden Troll")
	var giant: DeckbuilderCard = _in_deck("Hill Giant")
	_click(_strip_of(bolt))

	_screen.right_click_at(_strip_of(troll))
	assert_eq(_screen.pinned(), troll)
	assert_eq(_screen.selected_cards(), [bolt] as Array[DeckbuilderCard])
	_screen.drag_to(_strip_of(giant))
	assert_eq(_screen.inspected(), troll, "The Pinned card holds the Inspector.")

	_screen.right_click_at(_strip_of(bolt))
	assert_eq(_screen.pinned(), bolt, "One card, pinned and selected.")
	assert_eq(_screen.selected_cards(), [bolt] as Array[DeckbuilderCard])

	_click(_strip_of(bolt))
	assert_eq(_screen.pinned(), bolt, "No longer selected, it is still pinned.")
	assert_eq(_screen.selected_cards(), NONE)

	_click(_strip_of(troll))
	_click(_column_point(5))
	assert_eq(_screen.pinned(), bolt, "A click on bare space lets only the Selected cards go.")

	_click(_strip_of(troll))
	_screen.right_click_at(_column_point(5))
	assert_null(_screen.pinned())
	assert_eq(_screen.selected_cards(), [troll] as Array[DeckbuilderCard],
			"A right-click on nothing lets only the Pinned card go.")
	_screen.drag_to(_strip_of(giant))
	assert_eq(_screen.inspected(), giant, "With none pinned the Inspector shows the card under the cursor.")


## MS13: the Pinned card stays pinned when it is dropped with the Selected cards.
func test_the_pinned_card_stays_pinned_through_a_drop() -> void:
	var bolt: DeckbuilderCard = _in_deck("Lightning Bolt")
	var troll: DeckbuilderCard = _in_deck("Uthden Troll")
	_click(_strip_of(bolt))
	_click(_strip_of(troll))
	_screen.right_click_at(_strip_of(bolt))

	_drag(_strip_of(troll), _place_point(0, 0))

	assert_eq(_deck.cards_in(0), [bolt, troll] as Array[DeckbuilderCard])
	assert_eq(_screen.pinned(), bolt)
	assert_eq(_screen.selected_cards(), NONE)


## MS14: with real mouse events, two clicks and a drag move both cards.
func test_real_mouse_events_select_two_cards_and_drag_them_together() -> void:
	var bolt: DeckbuilderCard = _in_deck("Lightning Bolt")
	var troll: DeckbuilderCard = _in_deck("Uthden Troll")
	for card: DeckbuilderCard in [bolt, troll]:
		_screen._input(_button_event(_strip_of(card), true))
		_screen._input(_button_event(_strip_of(card), false))
	assert_eq(_screen.selected_cards(), [bolt, troll] as Array[DeckbuilderCard])

	_screen._input(_button_event(_strip_of(troll), true))
	_screen._input(_motion_event(_place_point(0, 0)))
	_screen._input(_button_event(_place_point(0, 0), false))

	assert_eq(_deck.cards_in(0), [bolt, troll] as Array[DeckbuilderCard])
	assert_eq(_screen.selected_cards(), NONE)


## A left-click at [param point]: the button down and up where it went down.
func _click(point: Vector2) -> void:
	_screen.press_at(point)
	_screen.release_at(point)


## A double-click at [param point] as the mouse makes one: a click, then a press that is the
## double-click, then the button let go.
func _double_click(point: Vector2) -> void:
	_click(point)
	_screen.double_click_at(point)
	_screen.release_at(point)


func _drag(from: Vector2, to: Vector2) -> void:
	_screen.press_at(from)
	_screen.drag_to(to)
	_screen.release_at(to)


## Types [param text] in the Collection's search box.
func _search(text: String) -> void:
	_screen.filter_bar().search_box().text = text
	_screen.filter_bar().search_box().text_changed.emit(text)


## A point on the name strip of a Deck card, which shows even under the cards after it.
func _strip_of(card: DeckbuilderCard) -> Vector2:
	return _screen.column_face(card).global_position + Vector2(40, 8)


## Where [param card] shows in the Collection pane, scrolled into view first.
func _in_collection(card: DeckbuilderCard) -> Vector2:
	return Fixture.scroll_to(_screen, card).get_global_rect().get_center()


## A point low in [param column], under its cards.
func _column_point(column: int) -> Vector2:
	var place: Rect2 = _screen.layout().column(column)
	return Vector2(place.get_center().x, place.end.y - 20.0)


## The point over [param column] that drops at [param place] in it.
func _place_point(column: int, place: int) -> Vector2:
	var places: DeckbuilderLayout = _screen.layout()
	return Vector2(places.column(column).get_center().x,
			_screen.column_scroll(column).global_position.y + places.fan_step() * place + 1.0)


## The first card in the Deck whose base is named [param card_name] and that has no Mods.
func _in_deck(card_name: String) -> DeckbuilderCard:
	for card: DeckbuilderCard in _deck.cards():
		if card.run_card.base.name == card_name and card.mods.is_empty():
			return card
	return null


## A plain copy of the card named [param card_name] that is not in the Deck.
func _spare(card_name: String) -> DeckbuilderCard:
	for card: DeckbuilderCard in _sample.collection.cards():
		if card.run_card.base.name == card_name and card.mods.is_empty() and not _deck.contains(card):
			return card
	return null


func _escape() -> InputEventKey:
	var escape: InputEventKey = InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	return escape


func _button_event(point: Vector2, is_pressed: bool) -> InputEventMouseButton:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = is_pressed
	event.position = point
	return event


func _motion_event(point: Vector2) -> InputEventMouseMotion:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = point
	return event
