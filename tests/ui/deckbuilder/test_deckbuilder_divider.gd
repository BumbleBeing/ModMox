extends GutTest
## The Divider between the Collection and the deck columns: dragging it gives one pane the
## height the other loses, it stops at both limits, a double-click puts it back, and it
## leaves the cards alone.

const Fixture: GDScript = preload("res://tests/ui/deckbuilder/support/deckbuilder_fixture.gd")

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


func test_a_press_on_the_divider_picks_up_no_card_and_clears_nothing() -> void:
	var lions: DeckbuilderCard = _spare("Savannah Lions")
	_screen.right_click_at(_in_collection(lions))
	assert_eq(_screen.selected(), lions)
	# Just inside the Collection pane, over a card's bottom edge, is still the Divider.
	var from: Vector2 = _on_divider() - Vector2(0, DeckbuilderLayout.GUTTER / 2.0 + 2.0)

	_screen.press_at(from)
	_screen.drag_to(from + Vector2(0, 80))

	assert_null(_screen.held_face())
	assert_eq(_screen.drop_column(), WorkingDeck.NO_COLUMN)
	_screen.release_at(from + Vector2(0, 80))
	assert_eq(_screen.selected(), lions)
	assert_eq(_deck.cards().size(), 40)
	assert_almost_eq(_screen.collection_pane().size.y, DeckbuilderLayout.DEFAULT_COLLECTION_HEIGHT + 80.0, 0.01)


func test_a_carried_card_passes_over_the_divider() -> void:
	var card: DeckbuilderCard = _deck.cards_in(1)[0]
	var from: Vector2 = _screen.column_face(card).global_position + Vector2(40, 8)

	_screen.press_at(from)
	_screen.drag_to(_on_divider())

	assert_not_null(_screen.held_face())
	assert_eq(_screen.drop_column(), WorkingDeck.NO_COLUMN)
	_screen.release_at(_on_divider())
	assert_false(_deck.contains(card), "Let go on the gutter, it leaves the Deck as anywhere outside the columns.")
	assert_almost_eq(_screen.collection_pane().size.y, DeckbuilderLayout.DEFAULT_COLLECTION_HEIGHT, 0.01)


## The middle of the Divider, where it is now.
func _on_divider() -> Vector2:
	return _screen.layout().divider().get_center()


## Where [param card] shows in the Collection pane, scrolled into view first.
func _in_collection(card: DeckbuilderCard) -> Vector2:
	return Fixture.scroll_to(_screen, card).get_global_rect().get_center()


## A plain copy of the card named [param card_name] that is not in the Deck.
func _spare(card_name: String) -> DeckbuilderCard:
	for card: DeckbuilderCard in _sample.collection.cards():
		if card.run_card.base.name == card_name and card.mods.is_empty():
			return card
	return null
