extends GutTest
## A5 (changed on 2026-12-07, ADR 0029 amended): in the deckbuilder a Mod is applied from the
## Satchel, which its Satchel button opens over the screen. A Mod applied there changes the card
## at once, wherever it shows, and has nothing to do with saving. A free basic land modded there
## joins the Collection and no Deck, the Working Deck included.

const Fixture: GDScript = preload("res://tests/ui/deckbuilder/support/deckbuilder_fixture.gd")
const Page := SatchelEntries.Page
const OUTSIDE: Vector2 = Vector2(170, 900)

var _sample: Run
var _screen: DeckbuilderScreen
var _deck: WorkingDeck
var _went_to: Array[String] = []


func before_each() -> void:
	_went_to = []
	_sample = DeckbuilderSample.make()
	_screen = DeckbuilderScreen.new()
	_screen.starts_itself = false
	_screen.navigate = func(scene: String) -> void: _went_to.append(scene)
	add_child_autofree(_screen)
	_screen.size = Vector2(1920, 1080)
	_screen.begin(_sample, _sample.deckbox.active())
	_deck = _screen.working_deck()
	await wait_process_frames(2)


func after_each() -> void:
	await wait_process_frames(2)


func test_the_satchel_button_opens_the_satchel_over_the_deckbuilder() -> void:
	assert_false(_screen.satchel().is_open())

	_screen.satchel_button().pressed.emit()

	assert_true(_screen.satchel().is_open())


func test_nothing_behind_the_satchel_takes_clicks_and_escape_closes_it() -> void:
	var bolt: DeckbuilderCard = _deck.cards_in(1)[0]
	_screen.right_click_at(_strip_of(bolt))
	_screen.satchel_button().pressed.emit()

	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	click.position = _strip_of(_deck.cards_in(2)[0])
	_screen._input(click)
	assert_eq(_screen.pinned(), bolt)

	_screen._input(_escape())
	assert_false(_screen.satchel().is_open())
	assert_eq(_screen.pinned(), bolt, "Escape closed the Satchel and left the Pinned card.")


func test_escape_closes_the_collection_window_before_the_satchel() -> void:
	await _open_apply(_held("Ember"))
	assert_not_null(_window())

	_screen._input(_escape())
	await wait_process_frames(2)
	assert_null(_window())
	assert_true(_screen.satchel().is_open(), "The Satchel is still open under it.")

	_screen._input(_escape())
	assert_false(_screen.satchel().is_open())


## A5: applied from the deckbuilder's Satchel, the card is changed at once in the Working Deck,
## and applying has nothing to do with saving.
func test_a_mod_applied_from_the_satchel_changes_the_card_everywhere_at_once() -> void:
	var bears: DeckbuilderCard = _deck.cards_in(2)[2]
	assert_eq(DeckbuilderLooks.look_of(bears).name, "Grizzly Bears")
	var ember: Mod = _held("Ember")
	var held_before: int = _sample.held_mods.count_of(ember)
	await _open_apply(ember)
	assert_eq(_window().tag_of(bears), CollectionWindow.IN_THIS_DECK, "A card in the Working Deck is marked.")
	var spare: DeckbuilderCard = _spare("Savannah Lions")
	assert_eq(_window().tag_of(spare), "", "One in no Deck carries no tag.")

	_choose(bears)
	_window().confirm_button().pressed.emit()
	await wait_process_frames(2)

	assert_null(_window())
	assert_eq(bears.mods, [ember] as Array[Mod])
	assert_eq(_sample.held_mods.count_of(ember), held_before - 1)
	assert_eq(_deck.column_of(bears), 2, "It stays in the column it was in.")
	assert_false(_deck.has_unsaved_changes(), "Applying a Mod has nothing to do with saving.")
	assert_eq(_screen.column_face(bears).title_text().shown_text(), "Ember Grizzly Bears")
	assert_eq(_screen.collection_face(bears).title_text().shown_text(), "Ember Grizzly Bears")


## A5: it stays changed when the Hero leaves without saving, and leaving asks nothing.
func test_a_mod_applied_stays_when_the_hero_leaves_without_saving() -> void:
	var bears: DeckbuilderCard = _deck.cards_in(2)[2]
	var ember: Mod = _held("Ember")
	await _open_apply(ember)
	_choose(bears)
	_window().confirm_button().pressed.emit()
	await wait_process_frames(2)
	_screen.satchel().close()

	_screen.exit_button().pressed.emit()

	assert_null(_screen.exit_prompt(), "The Mod is already on the card for good; there is nothing to ask about.")
	assert_eq(_went_to, [DeckbuilderScreen.MENU] as Array[String])
	assert_eq(bears.mods, [ember] as Array[Mod])
	var reopened: WorkingDeck = WorkingDeck.new(_sample.collection, _sample.deckbox, _sample.basic_lands,
			_sample.deckbox.active())
	assert_true(reopened.contains(bears))
	assert_eq(DeckbuilderLooks.look_of(bears).name, "Ember Grizzly Bears")


## A3: a free basic land modded from the deckbuilder's Satchel shows in the Collection and
## joins no Deck: the Working Deck's free basic lands are what they were.
func test_a_free_basic_land_modded_shows_in_the_collection_and_joins_no_deck() -> void:
	var ancient: Mod = Fixture.word_mod("Ancient")
	_sample.held_mods.add(ancient)
	var forests: int = _deck.basic_land_count("Forest")
	var in_deck: int = _deck.size()
	var owned: int = _sample.collection.cards().size()
	await _open_apply(ancient)
	var lands: Array[DeckbuilderCard] = _window().shown_cards().slice(-5)
	assert_eq(Fixture.names(lands), ["Plains", "Island", "Swamp", "Mountain", "Forest"] as Array[String])

	_choose(lands[4])
	_window().confirm_button().pressed.emit()
	await wait_process_frames(2)

	assert_eq(_sample.collection.cards().size(), owned + 1)
	var forest: DeckbuilderCard = _sample.collection.cards().back()
	assert_eq(DeckbuilderLooks.look_of(forest).name, "Ancient Forest")
	assert_false(_deck.contains(forest), "It is in no Deck until the Hero puts it in one.")
	assert_eq(_deck.size(), in_deck)
	assert_eq(_deck.basic_land_count("Forest"), forests)
	assert_true(_screen.shown_cards().has(forest), "It shows in the Collection from now on.")
	assert_false(_deck.has_unsaved_changes())


## MS12 (Selecting several cards in the deckbuilder): the Selected cards stay selected through
## a Mod applied to one of them, which still moves with the rest.
func test_the_selected_cards_survive_a_mod_applied_to_one_of_them() -> void:
	var bears: DeckbuilderCard = _deck.cards_in(2)[2]
	var troll: DeckbuilderCard = _deck.cards_in(3)[0]
	var ember: Mod = _held("Ember")
	for card: DeckbuilderCard in [bears, troll]:
		_screen.press_at(_strip_of(card))
		_screen.release_at(_strip_of(card))

	await _open_apply(ember)
	_choose(bears)
	_window().confirm_button().pressed.emit()
	await wait_process_frames(2)
	_screen.satchel().close()

	assert_eq(bears.mods, [ember] as Array[Mod])
	assert_eq(_screen.selected_cards(), [bears, troll] as Array[DeckbuilderCard])
	var on_column_0: Vector2 = _screen.layout().column(0).get_center()
	_screen.press_at(_strip_of(troll))
	_screen.drag_to(on_column_0)
	_screen.release_at(on_column_0)
	assert_eq(_deck.cards_in(0), [bears, troll] as Array[DeckbuilderCard])


## The Satchel opened from its button on its Mods page, and the Collection Window opened there
## for [param mod].
func _open_apply(mod: Mod) -> void:
	_screen.satchel_button().pressed.emit()
	_screen.satchel().show_page(Page.MODS)
	await wait_process_frames(2)
	_screen.satchel().apply_button_of(mod.name).pressed.emit()
	await wait_process_frames(2)


func _window() -> CollectionWindow:
	return _screen.satchel().collection_window()


## A left click on [param card] in the Collection Window.
func _choose(card: DeckbuilderCard) -> void:
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	_window().cell_of(card).gui_input.emit(click)


func _escape() -> InputEventKey:
	var escape: InputEventKey = InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	return escape


## The held Mod named [param mod_name].
func _held(mod_name: String) -> Mod:
	for mod: Mod in _sample.held_mods.kinds():
		if mod.name == mod_name:
			return mod
	return null


func _strip_of(card: DeckbuilderCard) -> Vector2:
	return _screen.column_face(card).get_global_rect().position + Vector2(20, 8)


## A plain copy of the card named [param card_name] that is not in the Deck.
func _spare(card_name: String) -> DeckbuilderCard:
	for card: DeckbuilderCard in _sample.collection.cards():
		if card.run_card.base.name == card_name and card.mods.is_empty() and not _deck.contains(card):
			return card
	return null
