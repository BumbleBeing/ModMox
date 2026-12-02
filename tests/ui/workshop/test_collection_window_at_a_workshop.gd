extends GutTest
## CW7 to CW12 (milestone 25, signed off as prototypes/workshop_screen/ step 3): the Collection
## Window for a Removal and for a Duplication, opened by the Workshop's two Choose a Card
## buttons and driven by real mouse events. For a Removal a card with no Mod and no Hex is
## gray, and the selected card's are listed in the Inspector's Mods panel under "Choose one to
## remove.", where a click chooses one and Remove takes it off for 60. For a Duplication a
## Power-9 card and a card with a Unique Mod are gray, and Duplicate makes an exact second Run
## Card for the card's Store price as it is and closes the window. Changed after milestone 29:
## the Workshop's Sell Cards opens it for a sale, as the Store's does.

const Sample := preload("res://tests/support/store_sample.gd")
const CARDS: String = "res://content/cards/alpha/%s.tres"
const MODS: String = "res://content/mods/%s.tres"
const ANCESTRAL_RECALL: String = "res://content/cards/alpha/ancestral_recall.tres"
## The sample Collection, in the order taken in.
const FILES: Array[String] = [
	"grizzly_bears", "llanowar_elves", "serra_angel", "shivan_dragon", "counterspell", "lightning_bolt",
	"giant_growth", "savannah_lions", "white_knight", "terror", "fog", "shatter",
]

var _run: Run
var _viewport: SubViewport
var _screen: WorkshopScreen
var _went_to: Array[String] = []
var _cards: Dictionary[String, DeckbuilderCard] = {}
var _strong: Mod
var _tough: Mod
var _burden: Mod


func before_each() -> void:
	_went_to = []
	RunFlow.clear()
	_run = Run.debug(4)
	RunFlow.start(_run)
	RunFlow.finish_intro()
	WorkshopScreen.walk_to_a_workshop(_run)
	RunFlow.arrive()
	_strong = load(MODS % "strong") as Mod
	_tough = load(MODS % "tough") as Mod
	_burden = Sample.hex("Burden")
	_hold_sample()
	# Enough for a Removal's Choose a Card; a test that needs other gold sets it.
	_run.gold = 500


func after_each() -> void:
	if _viewport != null and is_instance_valid(_viewport):
		await _move_mouse(Vector2(1910, 1070))
	RunFlow.clear()
	await wait_process_frames(2)


## CW7: for a Removal the window is titled "Remove Mods/Hexes", and a card with no Mod and no
## Hex is gray and takes no clicks.
func test_for_a_removal_it_is_titled_and_a_card_with_nothing_on_it_is_gray() -> void:
	await _open_window(true)

	assert_eq(_window().title_text(), "Remove Mods/Hexes")
	assert_true(_window().is_gray(_cards["llanowar_elves"]))
	assert_false(_window().is_gray(_cards["grizzly_bears"]))
	assert_false(_window().is_gray(_cards["serra_angel"]), "a Hex is something to remove")
	await _click(_center(_window().cell_of(_cards["llanowar_elves"])))
	assert_null(_window().selected())


## CW7: the selected card's Mods and Hexes are listed under "Choose one to remove." in the Mods
## panel, which takes the Card Text panel's room.
func test_the_selected_cards_mods_are_listed_under_choose_one_to_remove() -> void:
	await _open_window(true)

	await _click(_center(_window().cell_of(_cards["grizzly_bears"])))

	assert_eq(_window().selected(), _cards["grizzly_bears"])
	assert_eq(_window().choose_heading(), "Choose one to remove.")
	assert_eq(_window().mod_choices().size(), 2)
	assert_false(_window().is_card_text_shown(), "the Mods panel takes the Card Text panel's room")


## CW8: Remove is off until one is chosen, and a click on one rings it.
func test_remove_is_off_until_one_is_chosen() -> void:
	_run.gold = 500
	await _open_window(true)
	await _click(_center(_window().cell_of(_cards["grizzly_bears"])))

	assert_eq(_window().confirm_words(), "Remove")
	assert_eq(_window().confirm_price(), "60")
	assert_true(_window().confirm_button().disabled, "nothing chosen yet")
	await _click(_center(_window().mod_choices()[1]))

	assert_eq(_window().chosen_mod(), 1)
	assert_true(_window().is_choice_ringed(1))
	assert_false(_window().is_choice_ringed(0))
	assert_false(_window().confirm_button().disabled)


## CW8: Remove is off while 60 cannot be paid.
func test_remove_is_off_while_60_cannot_be_paid() -> void:
	_run.gold = 60
	await _open_window(true)
	_run.gold = 59
	await _click(_center(_window().cell_of(_cards["grizzly_bears"])))
	await _click(_center(_window().mod_choices()[0]))

	assert_true(_window().confirm_button().disabled)


## CW8: Remove takes a Mod off into the Satchel: the card's name and face change, and the gold
## counts down in the window and on the Workshop.
func test_remove_takes_a_mod_off_into_the_satchel() -> void:
	_run.gold = 500
	await _open_window(true)
	var card: DeckbuilderCard = _cards["grizzly_bears"]
	var face: CardFace = _window().face_of(card)
	var held: int = _run.held_mods.count_of(_strong)
	await _click(_center(_window().cell_of(card)))
	await _click(_center(_window().mod_choices()[0]))

	await _click(_center(_window().confirm_button()))
	await wait_process_frames(3)

	assert_eq(card.mods, [_tough] as Array[Mod])
	assert_eq(card.card_name(), "Tough Grizzly Bears")
	assert_eq(_run.held_mods.count_of(_strong), held + 1)
	assert_ne(_window().face_of(card), face, "its face is drawn again")
	assert_eq(_run.gold, 440)
	assert_eq(_window().gold_text(), "440")
	assert_eq(_screen.gold_text(), "440")


## CW8: a removed Hex is gone, held nowhere.
func test_remove_takes_a_hex_off_and_it_is_gone() -> void:
	_run.gold = 500
	await _open_window(true)
	var kinds: Array[Mod] = _run.held_mods.kinds()
	await _click(_center(_window().cell_of(_cards["serra_angel"])))
	await _click(_center(_window().mod_choices()[0]))

	await _click(_center(_window().confirm_button()))

	assert_false(_cards["serra_angel"].is_modified())
	assert_eq(_run.held_mods.kinds(), kinds)


## CW9: the card stays selected while it has another Mod or Hex, and is gray once it has none.
func test_the_card_stays_selected_while_it_has_another() -> void:
	_run.gold = 500
	await _open_window(true)
	var card: DeckbuilderCard = _cards["grizzly_bears"]
	await _click(_center(_window().cell_of(card)))
	await _click(_center(_window().mod_choices()[0]))
	await _click(_center(_window().confirm_button()))

	assert_eq(_window().selected(), card, "it still has Tough")
	assert_eq(_window().mod_choices().size(), 1)
	assert_eq(_window().chosen_mod(), -1, "nothing chosen until a click chooses again")
	await _click(_center(_window().mod_choices()[0]))
	await _click(_center(_window().confirm_button()))

	assert_null(_window().selected())
	assert_true(_window().is_gray(card))


## CW10: with no Mod or Hex on any card, the window reads "None of your cards has a Mod or a
## Hex."
func test_with_nothing_to_remove_the_window_says_so() -> void:
	for card: DeckbuilderCard in _run.collection.cards():
		while card.is_modified():
			card.detach(0)
	await _open_window(true)

	assert_eq(_window().empty_text(), "None of your cards has a Mod or a Hex.")
	assert_true(_window().shown_cards().is_empty())


## CW11: for a Duplication the window is titled "Duplicate a Card", and a Power-9 card and a
## card with a Unique Mod are gray.
func test_for_a_duplication_it_is_titled_and_power_9_and_unique_are_gray() -> void:
	var power_nine: DeckbuilderCard = _run.collection.add(_run_card(ANCESTRAL_RECALL))
	_cards["shivan_dragon"].attach(Sample.mod("Unique Mod", Mod.Rarity.UNIQUE))
	await _open_window(false)

	assert_eq(_window().title_text(), "Duplicate a Card")
	assert_true(_window().is_gray(power_nine))
	assert_true(_window().is_gray(_cards["shivan_dragon"]))
	assert_false(_window().is_gray(_cards["llanowar_elves"]))
	assert_false(_window().is_gray(_cards["grizzly_bears"]))


## CW11: the button reads "Duplicate" with the card's Store price, off while the gold does not
## cover it.
func test_the_button_reads_duplicate_with_the_store_price() -> void:
	var card: DeckbuilderCard = _cards["grizzly_bears"]
	_run.gold = Prices.of_card(card)
	await _open_window(false)

	await _click(_center(_window().cell_of(card)))

	assert_eq(_window().confirm_words(), "Duplicate")
	assert_eq(_window().confirm_price(), str(Prices.of_card(card)))
	assert_false(_window().confirm_button().disabled)
	_run.gold -= 1
	await _click(_center(_window().cell_of(card)))
	await _click(_center(_window().cell_of(card)))
	assert_true(_window().confirm_button().disabled, "off while the gold does not cover it")


## CW12: Duplicate adds an exact second Run Card, its Mods and Hexes included, to the
## Collection and to no Deck, counts the gold down and closes the window.
func test_duplicate_adds_an_exact_copy_and_closes_the_window() -> void:
	_run.gold = 5000
	var card: DeckbuilderCard = _cards["grizzly_bears"]
	var price: int = Prices.of_card(card)
	var before: Array[DeckbuilderCard] = _run.collection.cards()
	await _open_window(false)
	await _click(_center(_window().cell_of(card)))

	await _click(_center(_window().confirm_button()))
	await wait_process_frames(2)

	var made: Array[DeckbuilderCard] = _run.collection.cards().filter(func(owned: DeckbuilderCard) -> bool:
		return not before.has(owned))
	assert_eq(made.size(), 1)
	assert_eq(made[0].mods, card.mods)
	assert_eq(made[0].card_name(), card.card_name())
	for deck: Deck in _run.deckbox.decks():
		assert_false(deck.card_ids.has(made[0].id))
	assert_eq(_run.gold, 5000 - price)
	assert_null(_screen.collection_window(), "the window closed")
	assert_eq(_screen.gold_text(), str(5000 - price))


## Changed after milestone 29: for a Removal one card is selected at a time, a click on
## another selecting it in place of the first, and a right-click lets it go, its Mods with it.
func test_for_a_removal_one_card_is_selected_at_a_time() -> void:
	await _open_window(true)
	var first: DeckbuilderCard = _cards["grizzly_bears"]
	var second: DeckbuilderCard = _cards["serra_angel"]
	await _click(_center(_window().cell_of(first)))

	await _click(_center(_window().cell_of(second)))

	assert_eq(_window().selected_cards(), [second] as Array[DeckbuilderCard])
	assert_false(_window().is_ringed(first))
	await _click(_center(_window().cell_of(second)), MOUSE_BUTTON_RIGHT)
	assert_null(_window().selected())
	assert_false(_window().is_ringed(second))
	assert_eq(_window().mod_choices(), [] as Array[PanelContainer])


## Changed after milestone 29: the Workshop's Sell Cards opens it titled "Sell Cards", where a
## Power-9 card is gray, and the button reads "Sell" with a quarter of the card's Store price.
func test_sell_cards_opens_it_for_a_sale() -> void:
	var power_nine: DeckbuilderCard = _run.collection.add(_run_card(ANCESTRAL_RECALL))
	var card: DeckbuilderCard = _cards["shivan_dragon"]
	await _open_for_selling()

	assert_eq(_window().title_text(), "Sell Cards")
	assert_true(_window().is_gray(power_nine))
	await _click(_center(_window().cell_of(card)))
	assert_eq(_window().confirm_words(), "Sell")
	assert_eq(_window().confirm_price(), str(Prices.of_card(card) / 4))


## Changed after milestone 29: Sell takes the card out of the Collection and every Deck, and
## the gold counts up in the window and on the Workshop, where Removal's price the gold now
## covers is red no longer and its Choose a Card is on.
func test_a_sale_counts_the_workshops_gold_up() -> void:
	var card: DeckbuilderCard = _cards["llanowar_elves"]
	var paid: int = Prices.of_card(card) / 4
	_run.gold = Prices.REMOVAL - paid
	await _open_for_selling()
	assert_true(_screen.is_removal_price_red())

	await _click(_center(_window().cell_of(card)))
	await _click(_center(_window().confirm_button()))
	await wait_process_frames(2)

	assert_false(_run.collection.owns(card))
	for deck: Deck in _run.deckbox.decks():
		assert_false(deck.card_ids.has(card.id), deck.name)
	assert_eq(_run.gold, Prices.REMOVAL)
	assert_eq(_window().gold_text(), str(_run.gold))
	assert_eq(_screen.gold_text(), str(_run.gold))
	assert_false(_screen.is_removal_price_red())
	assert_false(_screen.removal_button().disabled)


## The sample Collection: twelve cards, Grizzly Bears with Strong and Tough, Serra Angel with
## the Hex Burden, and the rest plain, two of them in a Deck.
func _hold_sample() -> void:
	_run.collection = Collection.new()
	_run.deckbox = Deckbox.new()
	_cards.clear()
	for file: String in FILES:
		_cards[file] = _run.collection.add(_run_card(CARDS % file))
	_cards["grizzly_bears"].attach(_strong)
	_cards["grizzly_bears"].attach(_tough)
	_cards["serra_angel"].attach(_burden)
	var deck: Deck = Deck.new()
	deck.name = "Aggro"
	deck.card_ids = [_cards["grizzly_bears"].id, _cards["llanowar_elves"].id] as Array[int]
	_run.deckbox.put(deck)


func _run_card(path: String) -> MmRunCard:
	var run_card: MmRunCard = MmRunCard.new()
	run_card.base = load(path) as MmCardDefinition
	return run_card


## The Workshop in a viewport of its own, with its Collection Window opened by Removal's
## Choose a Card if [param for_removal], or else by Duplication's.
func _open_window(for_removal: bool) -> void:
	await _open_workshop()
	await _open_by(_screen.removal_button() if for_removal else _screen.duplication_button())


## The Workshop in a viewport of its own, with its Collection Window opened by Sell Cards.
func _open_for_selling() -> void:
	await _open_workshop()
	await _open_by(_screen.button_named("Sell Cards"))


func _open_workshop() -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(1920, 1080)
	_viewport.gui_disable_input = false
	add_child_autofree(_viewport)
	_screen = WorkshopScreen.new()
	_screen.starts_itself = false
	_screen.navigate = func(scene: String) -> void: _went_to.append(scene)
	_viewport.add_child(_screen)
	_screen.size = Vector2(1920, 1080)
	_screen.begin(_run)
	await wait_process_frames(3)


## Opens the Collection Window by a click on [param button].
func _open_by(button: Button) -> void:
	await _click(_center(button))
	assert_not_null(_screen.collection_window(), "%s opened the Collection Window" % button.text)
	# Every face is made a few each frame.
	await wait_process_frames(12)


func _window() -> CollectionWindow:
	return _screen.collection_window()


func _move_mouse(at: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	_viewport.push_input(motion)
	await wait_process_frames(2)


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
