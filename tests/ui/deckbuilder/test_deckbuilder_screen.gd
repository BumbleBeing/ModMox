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


func test_the_sample_run_owns_three_of_every_card_and_no_basic_lands() -> void:
	var cards: Array[DeckbuilderCard] = _sample.collection.cards()

	assert_eq(cards.size() % DeckbuilderSample.COPIES, 0)
	assert_eq(_sample.basic_lands.size(), 5)
	for card: DeckbuilderCard in cards:
		assert_false(card.is_basic_land())


func test_the_sample_run_owns_cards_from_every_set_not_only_alpha() -> void:
	var names: Array[String] = []
	for card: DeckbuilderCard in _sample.collection.cards():
		names.append(card.card_name())

	assert_has(names, "Stifle", "Stifle is in scourge/, a set folder of its own.")


func test_the_sample_deck_is_legal_and_saved() -> void:
	var deck: WorkingDeck = WorkingDeck.new(_sample.collection, _sample.deckbox, _sample.basic_lands, _sample.deckbox.active())

	assert_eq(deck.name, DeckbuilderSample.DECK_NAME)
	assert_eq(deck.size(), WorkingDeck.MINIMUM_SIZE)
	assert_true(deck.is_legal())
	assert_false(deck.has_unsaved_changes())


func test_the_sample_run_has_a_hexed_card_a_full_card_and_mods_to_apply() -> void:
	var hexed: int = 0
	var full: int = 0
	for card: DeckbuilderCard in _sample.collection.cards():
		full += 1 if not card.has_empty_mod_slot() else 0
		hexed += 1 if card.mods.any(func(mod: Mod) -> bool: return mod.is_hex) else 0

	assert_gt(hexed, 0)
	assert_gt(full, 0)
	assert_gt(_sample.held_mods.kinds().size(), 1)
	for mod: Mod in _sample.held_mods.kinds():
		assert_false(mod.is_hex, "The Hero never holds a Hex.")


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


func test_searching_keeps_the_same_bar_and_faces() -> void:
	var bar: FilterBar = _screen.filter_bar()
	var bolt: DeckbuilderCard = _owned("Lightning Bolt")
	var face: CardFace = _screen.collection_face(bolt)

	bar.search_box().text = "lightning"
	bar.search_box().text_changed.emit("lightning")

	assert_eq(_screen.filter_bar(), bar, "The bar is not rebuilt, so the search box keeps its cursor.")
	assert_eq(_screen.collection_face(bolt), face, "Nor is the card's face.")
	assert_null(_screen.collection_face(_owned("Serra Angel")))


func test_clearing_the_filter_shows_every_card_again() -> void:
	_screen.filter_bar().press("colorless")

	_screen.filter_bar().press("clear")

	for card: DeckbuilderCard in _sample.collection.cards():
		assert_not_null(_screen.collection_face(card))
	assert_eq(_screen.filter_bar().count_label().text, "%d cards" % _sample.collection.cards().size())


## A card in the Collection whose base card is named [param card_name], with no Mods.
func _owned(card_name: String) -> DeckbuilderCard:
	for card: DeckbuilderCard in _sample.collection.cards():
		if card.run_card.base.name == card_name and card.mods.is_empty():
			return card
	return null


func test_the_filter_bar_keeps_everything_inside_itself_whatever_the_sort_order() -> void:
	var bar: FilterBar = _screen.filter_bar()
	var pane: Rect2 = _screen.layout().filter_bar()

	for choice: int in bar.sort_box().item_count:
		bar.sort_box().select(choice)
		bar.sort_box().item_selected.emit(choice)
		await wait_process_frames(2)

		assert_lte(bar.count_label().get_global_rect().end.x, pane.end.x, bar.sort_box().text)
		assert_lte(bar.toggle("clear").get_global_rect().end.x, bar.count_label().get_global_rect().position.x + 0.5)


func test_the_screens_own_text_is_set_in_linux_libertine_and_the_cards_keep_their_fonts() -> void:
	var libertine: Font = DeckbuilderLook.regular()

	assert_not_null(libertine)
	assert_eq(_screen.count_label().get_theme_font("font"), libertine)
	assert_eq(_screen.name_box().get_theme_font("font"), libertine)
	assert_eq(_screen.sort_button().get_theme_font("font"), libertine)
	assert_eq(_screen.filter_bar().count_label().get_theme_font("font"), libertine)
	assert_eq(_screen.filter_bar().toggle("type:Creature").get_theme_font("font"), libertine)
	assert_ne(CardFonts.title(), libertine)
	assert_ne(CardFonts.body(), libertine)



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


## Letting go of the zoom slider throws every Collection face away to make it again at the
## new size. The art is kept through that, so only the faces are made again.
func test_art_is_kept_while_a_zoom_makes_the_faces_again() -> void:
	var library: ArtLibrary = ArtLibrary.shared()
	var cards: Array[DeckbuilderCard] = _screen.shown_cards()
	var view: float = _screen.collection_scroll().size.y
	var in_view: Vector2i = _screen.layout().collection_cells_near(0.0, view, cards.size(), 0.0)

	_screen.zoom_collection(DeckbuilderLayout.COLLECTION_CARD_SMALLEST)
	await wait_process_frames(2)

	for index: int in range(in_view.x, in_view.y):
		assert_true(library.is_kept(cards[index].art_key()), cards[index].art_key())


func _collection_faces_built() -> int:
	return _screen.collection_grid().get_children().filter(func(face: Node) -> bool: return face is CardFace).size()
