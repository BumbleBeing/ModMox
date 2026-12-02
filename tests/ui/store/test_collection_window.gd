extends GutTest
## CW1 to CW6 (milestone 24, signed off as prototypes/store_screen/): the Collection Window
## for selling, opened by the Store's Sell Cards and driven by real mouse events. It lays the
## Collection out eight to a row under the deckbuilder's filter bar, with the Inspector down
## its left; a card in Decks carries a tag; a click selects a card, and Sell sells it for a
## quarter of its Store price (changed after milestone 29 from a third), taking it out of the
## Collection and every Deck. Changed after milestone 29 too: a click on each of several cards
## selects them all, Sell sells them together, and a right-click lets them all go.

const CARDS: String = "res://content/cards/alpha/%s.tres"
const ANCESTRAL_RECALL: String = "res://content/cards/alpha/ancestral_recall.tres"
## The sample Collection, in the order taken in.
const FILES: Array[String] = [
	"grizzly_bears", "llanowar_elves", "serra_angel", "shivan_dragon", "counterspell", "lightning_bolt",
	"giant_growth", "savannah_lions", "white_knight", "terror", "fog", "shatter",
]

var _run: Run
var _viewport: SubViewport
var _screen: StoreScreen
var _went_to: Array[String] = []
var _cards: Dictionary[String, DeckbuilderCard] = {}


func before_each() -> void:
	_went_to = []
	RunFlow.clear()
	_run = Run.debug(4)
	RunFlow.start(_run)
	RunFlow.finish_intro()
	for id: int in _run.stage_visit.choices():
		if _run.stage_visit.map.nodes[id].kind == StageMap.Kind.STORE:
			_run.move_to(id)
	RunFlow.arrive()
	_hold_sample()


func after_each() -> void:
	if _viewport != null and is_instance_valid(_viewport):
		await _move_mouse(Vector2(1910, 1070))
	RunFlow.clear()
	await wait_process_frames(2)


## CW1: Sell Cards opens it over the dimmed Store, titled "Sell Cards"; the Store takes no
## clicks while it is open; Close closes it.
func test_sell_cards_opens_it_over_the_store_and_close_closes_it() -> void:
	await _open_window()

	assert_eq(_window().title_text(), "Sell Cards")
	var good: StoreGood = _screen.card_rows()[0][0]
	await _click(_center(_screen.target_of(good)))
	assert_null(_screen.selected(), "the Store under it takes no clicks")
	await _click(_center(_window().close_button()))
	await wait_process_frames(2)

	assert_null(_screen.collection_window())


## CW2: it shows the whole Collection eight to a row, and the filter bar narrows it.
func test_it_shows_the_whole_collection_eight_to_a_row() -> void:
	await _open_window()

	assert_eq(_window().shown_cards().size(), FILES.size())
	assert_eq(_window().columns(), 8)
	var first: Rect2 = _window().cell_of(_window().shown_cards()[0]).get_global_rect()
	var eighth: Rect2 = _window().cell_of(_window().shown_cards()[7]).get_global_rect()
	var ninth: Rect2 = _window().cell_of(_window().shown_cards()[8]).get_global_rect()
	assert_almost_eq(eighth.position.y, first.position.y, 0.5, "the eighth on the first row")
	assert_gt(ninth.position.y, first.position.y, "the ninth on the second")
	assert_almost_eq(ninth.position.x, first.position.x, 0.5)
	var search: LineEdit = _window().filter_bar().search_box()
	search.text = "Shivan"
	search.text_changed.emit(search.text)
	await wait_process_frames(2)
	assert_eq(_names(_window().shown_cards()), ["Shivan Dragon"] as Array[String])


## CW3: a card in Decks carries "In 1 Deck" or "In 2 Decks"; a card in none carries no tag.
func test_a_card_in_decks_carries_a_tag() -> void:
	await _open_window()

	assert_eq(_window().tag_of(_cards["grizzly_bears"]), "In 2 Decks")
	assert_eq(_window().tag_of(_cards["serra_angel"]), "In 1 Deck")
	assert_eq(_window().tag_of(_cards["shatter"]), "")


## CW4: a click selects a card, ringed and held in the Inspector; a click on it again lets it
## go; a gray card takes no clicks.
func test_a_click_selects_a_card_and_a_gray_one_takes_none() -> void:
	var power_nine: DeckbuilderCard = _run.collection.add(_run_card(ANCESTRAL_RECALL))
	await _open_window()
	var card: DeckbuilderCard = _cards["serra_angel"]

	await _click(_center(_window().cell_of(card)))
	assert_eq(_window().selected(), card)
	assert_true(_window().is_ringed(card))
	assert_eq(_window().inspected(), card)
	await _click(_center(_window().cell_of(card)))
	assert_null(_window().selected())
	assert_false(_window().is_ringed(card))

	assert_true(_window().is_gray(power_nine))
	await _click(_center(_window().cell_of(power_nine)))
	assert_null(_window().selected())


## CW5: the button reads "Sell" with a quarter of the card's Store price, rounded down, and
## "Currently in …" names its Decks.
func test_the_button_reads_sell_with_a_quarter_of_the_price() -> void:
	await _open_window()
	var card: DeckbuilderCard = _cards["grizzly_bears"]

	await _click(_center(_window().cell_of(card)))

	assert_eq(_window().confirm_words(), "Sell")
	assert_eq(_window().confirm_price(), str(Prices.of_card(card) / 4))
	assert_eq(_window().decks_line(), "Currently in Aggro and Control")


## CW5: "Currently in …" in each of its three forms.
func test_currently_in_names_one_two_or_three_decks() -> void:
	assert_eq(CollectionWindow.currently_in([] as Array[String]), "")
	assert_eq(CollectionWindow.currently_in(["Aggro"] as Array[String]), "Currently in Aggro")
	assert_eq(CollectionWindow.currently_in(["Aggro", "Control"] as Array[String]), "Currently in Aggro and Control")
	assert_eq(CollectionWindow.currently_in(["Aggro", "Control", "Midrange"] as Array[String]),
			"Currently in Aggro, Control, and Midrange")


## CW6: Sell takes the card out of the Collection and every Deck, the rest close up, and the
## gold counts up in the window and on the Store, where a price the gold now covers is red no
## longer.
func test_sell_takes_the_card_out_and_counts_the_gold_up() -> void:
	var cards: Array[StoreGood] = _run.store_stock().goods().filter(func(good: StoreGood) -> bool:
		return good.kind == StoreGood.Kind.CARD)
	cards.sort_custom(func(a: StoreGood, b: StoreGood) -> bool: return a.price() < b.price())
	var card: DeckbuilderCard = _cards["shivan_dragon"]
	var paid: int = Prices.of_card(card) / 4
	_run.gold = cards[0].price() - paid
	await _open_window()
	assert_true(_screen.is_price_red(cards[0]))
	var shown: Array[DeckbuilderCard] = _window().shown_cards()
	var next: DeckbuilderCard = shown[shown.find(card) + 1]
	var place: Vector2 = _window().cell_of(card).get_global_rect().position

	await _click(_center(_window().cell_of(card)))
	await _click(_center(_window().confirm_button()))
	await wait_process_frames(2)

	assert_false(_run.collection.owns(card))
	for deck: Deck in _run.deckbox.decks():
		assert_false(deck.card_ids.has(card.id), deck.name)
	assert_false(_window().shown_cards().has(card))
	assert_eq(_window().cell_of(next).get_global_rect().position, place, "the rest close up")
	assert_eq(_run.gold, cards[0].price())
	assert_eq(_window().gold_text(), str(_run.gold))
	assert_eq(_screen.gold_text(), str(_run.gold))
	assert_false(_screen.is_price_red(cards[0]))


## Changed after milestone 29: a click on each of several cards selects them all, each ringed,
## the Inspector holding the last; the button reads "Sell" with what they sell for together,
## and "Currently in …" names every Deck any of them is in, in the Deckbox's order.
func test_clicks_on_several_cards_select_them_all() -> void:
	await _open_window()
	var picked: Array[DeckbuilderCard] = [_cards["savannah_lions"], _cards["serra_angel"], _cards["shatter"]]

	for card: DeckbuilderCard in picked:
		await _click(_center(_window().cell_of(card)))

	assert_eq(_window().selected_cards(), picked)
	for card: DeckbuilderCard in picked:
		assert_true(_window().is_ringed(card), card.card_name())
	assert_eq(_window().inspected(), _cards["shatter"])
	assert_eq(_window().confirm_words(), "Sell")
	assert_eq(_window().confirm_price(), str(_paid_for(picked)))
	assert_false(_window().confirm_button().disabled)
	assert_eq(_window().decks_line(), "Currently in Control and Midrange")


## Changed after milestone 29: a click on one of the selected cards lets that one go, and the
## Inspector holds the last of the rest.
func test_a_click_on_a_selected_card_lets_only_it_go() -> void:
	await _open_window()
	var kept: DeckbuilderCard = _cards["grizzly_bears"]
	var let_go: DeckbuilderCard = _cards["fog"]
	await _click(_center(_window().cell_of(kept)))
	await _click(_center(_window().cell_of(let_go)))

	await _click(_center(_window().cell_of(let_go)))

	assert_eq(_window().selected_cards(), [kept] as Array[DeckbuilderCard])
	assert_true(_window().is_ringed(kept))
	assert_false(_window().is_ringed(let_go))
	assert_eq(_window().inspected(), kept)
	assert_eq(_window().confirm_price(), str(Prices.of_card(kept) / 4))


## Changed after milestone 29: Sell sells every selected card at once: each leaves the
## Collection and every Deck, nothing stays selected, and the gold counts up by what they sold
## for together, in the window and on the Store.
func test_sell_sells_every_selected_card() -> void:
	_run.gold = 0
	await _open_window()
	var picked: Array[DeckbuilderCard] = [_cards["grizzly_bears"], _cards["shivan_dragon"], _cards["fog"]]
	var paid: int = _paid_for(picked)
	for card: DeckbuilderCard in picked:
		await _click(_center(_window().cell_of(card)))

	await _click(_center(_window().confirm_button()))
	await wait_process_frames(2)

	for card: DeckbuilderCard in picked:
		assert_false(_run.collection.owns(card), card.card_name())
		assert_false(_window().shown_cards().has(card), card.card_name())
		for deck: Deck in _run.deckbox.decks():
			assert_false(deck.card_ids.has(card.id), "%s in %s" % [card.card_name(), deck.name])
	assert_eq(_window().selected_cards(), [] as Array[DeckbuilderCard])
	assert_true(_window().confirm_button().disabled)
	assert_eq(_run.gold, paid)
	assert_eq(_window().gold_text(), str(paid))
	assert_eq(_screen.gold_text(), str(paid))


## Changed after milestone 29: a right-click anywhere in the window, on a card or not, lets
## every selected card go, selects nothing, and turns Sell off.
func test_a_right_click_lets_every_selected_card_go() -> void:
	await _open_window()
	var picked: Array[DeckbuilderCard] = [_cards["grizzly_bears"], _cards["fog"]]
	for card: DeckbuilderCard in picked:
		await _click(_center(_window().cell_of(card)))

	await _click(_center(_window().cell_of(_cards["terror"])), MOUSE_BUTTON_RIGHT)

	assert_eq(_window().selected_cards(), [] as Array[DeckbuilderCard])
	for card: DeckbuilderCard in picked:
		assert_false(_window().is_ringed(card), card.card_name())
	assert_false(_window().is_ringed(_cards["terror"]), "a right-click selects nothing")
	assert_true(_window().confirm_button().disabled)
	assert_eq(_window().confirm_price(), "")
	assert_eq(_window().decks_line(), "")
	await _click(_center(_window().cell_of(picked[0])))
	var on_the_title: Rect2 = _window().window().get_global_rect()
	await _click(Vector2(on_the_title.get_center().x, on_the_title.position.y + 30), MOUSE_BUTTON_RIGHT)
	assert_eq(_window().selected_cards(), [] as Array[DeckbuilderCard], "off the cards too")


## The art of the cards near the view is asked for at once, for worker threads to load, and
## is kept when the window closes: opening it again loads none.
func test_its_cards_art_is_loaded_on_threads_and_kept_after_it_closes() -> void:
	var library: ArtLibrary = ArtLibrary.shared()
	library.forget_kept()
	await _open_window()

	for file: String in FILES:
		assert_true(library.is_kept(file) or library.is_loading(file), "%s is asked for" % file)
	await wait_until(func() -> bool: return FILES.all(
			func(file: String) -> bool: return _window().face_of(_cards[file]) != null), 5.0)
	await _click(_center(_window().close_button()))
	await wait_process_frames(2)

	assert_null(_screen.collection_window())
	for file: String in FILES:
		assert_true(library.is_kept(file), "%s is kept" % file)


## The run's Collection made small and known: twelve cards in three Decks. Grizzly Bears is in
## Aggro and Control, Serra Angel in Control alone, and Shatter in none.
func _hold_sample() -> void:
	_run.collection = Collection.new()
	_run.deckbox = Deckbox.new()
	_cards.clear()
	for file: String in FILES:
		_cards[file] = _run.collection.add(_run_card(CARDS % file))
	var decks: Dictionary[String, Array] = {
		"Aggro": ["grizzly_bears", "llanowar_elves", "shivan_dragon", "lightning_bolt"],
		"Control": ["grizzly_bears", "serra_angel", "counterspell"],
		"Midrange": ["giant_growth", "savannah_lions"],
	}
	for deck_name: String in decks:
		var deck: Deck = Deck.new()
		deck.name = deck_name
		for file: String in decks[deck_name]:
			deck.card_ids.append(_cards[file].id)
		_run.deckbox.put(deck)
	_run.deckbox.set_active(_run.deckbox.decks()[0])


func _run_card(path: String) -> MmRunCard:
	var run_card: MmRunCard = MmRunCard.new()
	run_card.base = load(path) as MmCardDefinition
	return run_card


## The Store in a viewport of its own, with its Collection Window opened by Sell Cards.
func _open_window() -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(1920, 1080)
	_viewport.gui_disable_input = false
	add_child_autofree(_viewport)
	_screen = StoreScreen.new()
	_screen.starts_itself = false
	_screen.navigate = func(scene: String) -> void: _went_to.append(scene)
	_viewport.add_child(_screen)
	_screen.size = Vector2(1920, 1080)
	_screen.begin(_run)
	await wait_process_frames(3)
	await _click(_center(_screen.button_named("Sell Cards")))
	assert_not_null(_screen.collection_window(), "Sell Cards opened the Collection Window")
	# Every face is made a few each frame.
	await wait_process_frames(6)


func _window() -> CollectionWindow:
	return _screen.collection_window()


func _names(cards: Array[DeckbuilderCard]) -> Array[String]:
	var names: Array[String] = []
	for card: DeckbuilderCard in cards:
		names.append(card.card_name())
	return names


func _move_mouse(at: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	_viewport.push_input(motion)
	await wait_process_frames(2)


## What [param cards] sell for together, each for a quarter of its Store price.
func _paid_for(cards: Array[DeckbuilderCard]) -> int:
	var paid: int = 0
	for card: DeckbuilderCard in cards:
		paid += Prices.of_card(card) / 4
	return paid


func _click(at: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	await _move_mouse(at)
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = button
		click.pressed = pressed
		click.position = at
		click.global_position = at
		_viewport.push_input(click)
	await wait_process_frames(2)


func _center(control: Control) -> Vector2:
	assert_not_null(control)
	return control.get_global_rect().get_center()
