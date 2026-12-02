extends GutTest
## The deckbuilder drawn from the made-up run: every card of the Deck in a column, every
## owned card in the Collection pane, and the Deck's name and size in the top bar.

var _sample: Run
var _screen: DeckbuilderScreen


func before_each() -> void:
	_sample = DeckbuilderSample.make()
	_screen = DeckbuilderScreen.new()
	_screen.starts_itself = false
	add_child_autofree(_screen)
	_screen.size = Vector2(1920, 1080)
	_screen.begin(_sample, _sample.deckbox.active())


func after_each() -> void:
	await wait_process_frames(2)


func test_every_card_in_the_deck_has_its_own_face_in_its_column() -> void:
	var deck: WorkingDeck = WorkingDeck.new(_sample.collection, _sample.deckbox, _sample.basic_lands, _sample.deckbox.active())
	var places: DeckbuilderLayout = _screen.layout()

	for column: int in WorkingDeck.COLUMN_COUNT:
		var cards: Array[DeckbuilderCard] = deck.cards_in(column)
		for index: int in cards.size():
			# A basic land is made fresh by each Working Deck, in the same order, so the
			# screen's own copy has the same identity.
			var shown: DeckbuilderCard = cards[index]
			var face: CardFace = _screen.column_face(shown)
			assert_not_null(face)
			if face == null:
				continue
			assert_almost_eq(face.position.y, places.fan_offset(index), 0.01)
			assert_almost_eq(face.position.x, places.fan_left(), 0.01)
			assert_true(places.column(column).has_point(face.global_position + Vector2(2, 2)),
					"%s is drawn in column %d." % [DeckbuilderLooks.look_of(shown).name, column])


func test_every_owned_card_is_in_the_collection_pane_and_those_in_the_deck_are_dimmed() -> void:
	var deck: WorkingDeck = WorkingDeck.new(_sample.collection, _sample.deckbox, _sample.basic_lands, _sample.deckbox.active())

	for card: DeckbuilderCard in _sample.collection.cards():
		var face: CardFace = _screen.collection_face(card)
		assert_not_null(face)
		if face != null:
			assert_eq(face.modulate.a < 1.0, deck.contains(card), DeckbuilderLooks.look_of(card).name)


func test_the_top_bar_shows_the_decks_name_and_size() -> void:
	assert_eq(_screen.name_box().text, DeckbuilderSample.DECK_NAME)
	assert_eq(_screen.count_label().text, "40 / 40 cards")



func test_a_filter_hides_the_cards_it_rules_out_and_packs_the_rest_from_the_first_cell() -> void:
	_screen.filter_bar().press("color:u")
	_screen.filter_bar().press("type:Instant")

	var shown: Array[DeckbuilderCard] = _screen.collection_filter().apply(_sample.collection.cards())
	assert_gt(shown.size(), 0)
	assert_lt(shown.size(), _sample.collection.cards().size())
	for card: DeckbuilderCard in _sample.collection.cards():
		assert_eq(_screen.collection_face(card) != null, shown.has(card), DeckbuilderLooks.look_of(card).name)
	assert_eq(_screen.collection_face(shown[0]).position, Vector2.ZERO)
	# Counted, not written down: the Collection grows with every card added to Content.
	assert_eq(_screen.filter_bar().count_label().text, "%d of %d" % [shown.size(), _sample.collection.cards().size()])


func test_clearing_the_filter_shows_every_card_again() -> void:
	_screen.filter_bar().press("colorless")

	_screen.filter_bar().press("clear")

	for card: DeckbuilderCard in _sample.collection.cards():
		assert_not_null(_screen.collection_face(card))
	assert_eq(_screen.filter_bar().count_label().text, "%d cards" % _sample.collection.cards().size())


## Opening builds only the Collection faces in view, not a face for every card: a run with
## hundreds of cards took seconds to open, most of it loading art no one could see yet. The
## half view of rows round them is made a few faces a frame after, so scrolling finds them
## made and never stalls.
func test_opening_builds_only_the_collection_faces_in_view_then_those_near_it() -> void:
	var places: DeckbuilderLayout = _screen.layout()
	var view: float = _screen.collection_scroll().size.y
	var count: int = _sample.collection.cards().size()
	var in_view: Vector2i = places.collection_cells_near(0.0, view, count, 0.0)
	var near: Vector2i = places.collection_cells_near(0.0, view, count)

	assert_eq(_collection_faces_built(), in_view.y - in_view.x, "Only those in view at once.")
	await wait_process_frames(30)
	assert_eq(_collection_faces_built(), near.y - near.x, "Then those near it, a few a frame.")
	assert_lt(_collection_faces_built(), count / 4, "Far fewer faces than cards.")


## Scrolling builds the faces that come near the view, each in its own cell.
func test_scrolling_builds_the_faces_that_come_into_view() -> void:
	var cards: Array[DeckbuilderCard] = _screen.shown_cards()
	var last: int = cards.size() - 1
	await wait_process_frames(2)

	_screen.collection_scroll().scroll_vertical = int(_screen.layout().collection_grid_height(cards.size()))
	await wait_process_frames(1)

	var bottom: Vector2 = _screen.layout().collection_cell(last).position
	var at_bottom: Array[Node] = _screen.collection_grid().get_children().filter(
		func(face: Node) -> bool: return (face as Control).visible and (face as Control).position == bottom)
	assert_eq(at_bottom.size(), 1, "The last card's face is made once it is near the view.")
	assert_gt(_collection_faces_built(), _screen.layout().collection_columns(), "The first rows are kept.")


## A card's face is made when it is asked for, wherever it is in the grid.
func test_a_far_cards_face_is_made_when_asked_for() -> void:
	var cards: Array[DeckbuilderCard] = _screen.shown_cards()
	var last: DeckbuilderCard = cards[cards.size() - 1]

	var face: CardFace = _screen.collection_face(last)

	assert_not_null(face)
	assert_eq(face.position, _screen.layout().collection_cell(cards.size() - 1).position)


## The art of the cards put in line is asked for as they are, for worker threads to load:
## a face is made once its art is ready, so making it loads nothing.
func test_the_art_of_cards_near_the_view_is_asked_for_before_their_faces_are_made() -> void:
	var library: ArtLibrary = ArtLibrary.shared()
	library.forget_kept()
	_screen.begin(_sample, _sample.deckbox.active())
	var cards: Array[DeckbuilderCard] = _screen.shown_cards()
	var view: float = _screen.collection_scroll().size.y
	var in_view: Vector2i = _screen.layout().collection_cells_near(0.0, view, cards.size(), 0.0)
	var near: Vector2i = _screen.layout().collection_cells_near(0.0, view, cards.size())

	assert_gt(near.y, in_view.y, "There are cards near the view and not in it.")
	for index: int in range(in_view.y, near.y):
		var key: String = cards[index].art_key()
		assert_true(library.is_kept(key) or library.is_loading(key), "%s is asked for" % key)
	await wait_process_frames(30)
	for index: int in range(in_view.y, near.y):
		assert_false(library.is_loading(cards[index].art_key()), "Its face made, its art is taken from its thread.")


func _collection_faces_built() -> int:
	return _screen.collection_grid().get_children().filter(func(face: Node) -> bool: return face is CardFace).size()
