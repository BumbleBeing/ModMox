extends GutTest
## Where the deckbuilder's parts sit at 1920 × 1080, and how a column fans its cards.

var _layout: DeckbuilderLayout


func before_each() -> void:
	_layout = DeckbuilderLayout.new(Vector2(1920, 1080))


func test_no_two_parts_overlap_and_all_are_on_the_screen() -> void:
	var parts: Array[Rect2] = [_layout.top_bar(), _layout.inspector(), _layout.filter_bar(), _layout.collection()]
	for column: int in WorkingDeck.COLUMN_COUNT:
		parts.append(_layout.column(column))
	var screen: Rect2 = Rect2(Vector2.ZERO, _layout.size)

	for index: int in parts.size():
		assert_true(screen.encloses(parts[index]), "Part %d is on the screen." % index)
		for other: int in range(index + 1, parts.size()):
			assert_false(parts[index].intersects(parts[other]), "Parts %d and %d do not overlap." % [index, other])


func test_the_divider_stops_at_a_row_of_the_collection_and_a_card_of_the_deck() -> void:
	_layout.collection_height = 0.0

	assert_almost_eq(_layout.collection().size.y, DeckbuilderLayout.COLLECTION_CARD_HEIGHT + 2.0 * DeckbuilderLayout.PAD,
			0.01, "One whole row at the default zoom.")

	_layout.collection_height = 5000.0

	var card: float = _layout.column_card_height()
	assert_almost_eq(_layout.deck().size.y, DeckbuilderLayout.COLUMN_HEADER + card + 2.0 * DeckbuilderLayout.COLUMN_PAD
			+ DeckbuilderLayout.SCROLL_BAR, 0.01, "Its header, one card at deck zoom 1 and the sideways scroll bar.")
	test_no_two_parts_overlap_and_all_are_on_the_screen()
	_layout.deck_zoom = DeckbuilderLayout.DECK_ZOOM_LARGEST
	_layout.collection_height = 5000.0
	assert_almost_eq(_layout.deck().size.y, DeckbuilderLayout.COLUMN_HEADER + card + 2.0 * DeckbuilderLayout.COLUMN_PAD
			+ DeckbuilderLayout.SCROLL_BAR, 0.01, "The limit does not follow the deck zoom.")


## The Collection's cells near the view: the rows it shows when scrolled [param top] pixels
## down, and half a view's rows above and below, so that a little scrolling finds its cards
## already made.
func test_the_collection_cells_near_the_view() -> void:
	var across: int = _layout.collection_columns()
	var row: float = _layout.collection_card_height + DeckbuilderLayout.CARD_GAP
	var view: float = row * 2.0

	assert_eq(_layout.collection_cells_near(0.0, view, 500), Vector2i(0, across * 3),
		"Two rows in view and one under them; none above the top.")
	assert_eq(_layout.collection_cells_near(row * 10.0, view, 500), Vector2i(across * 9, across * 13),
		"Rows 10 and 11 in view, with row 9 above and row 12 below.")
	assert_eq(_layout.collection_cells_near(row * 10.0, view, across * 11 + 2), Vector2i(across * 9, across * 11 + 2),
		"No further than the last card.")
	assert_eq(_layout.collection_cells_near(0.0, view, 0), Vector2i(0, 0))
	assert_eq(_layout.collection_cells_near(row * 10.0, view, 500, 0.0), Vector2i(across * 10, across * 12),
		"With no margin, only the rows in view.")
