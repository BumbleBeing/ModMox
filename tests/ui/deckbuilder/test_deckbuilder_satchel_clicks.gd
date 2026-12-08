extends GutTest
## The deckbuilder's Satchel under real mouse events, pushed through a viewport as a mouse
## does (ADR 0029 amended on 2026-12-07): its button opens it, a double-click that closes it
## moves no card under the cursor, and a basic land that took a Mod there stays pinned though
## it is in no Deck.

const Fixture: GDScript = preload("res://tests/ui/deckbuilder/support/deckbuilder_fixture.gd")
const Page := SatchelEntries.Page

var _sample: Run
var _viewport: SubViewport
var _screen: DeckbuilderScreen
var _deck: WorkingDeck


func before_each() -> void:
	_sample = DeckbuilderSample.make()
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(1920, 1080)
	_viewport.gui_disable_input = false
	add_child_autofree(_viewport)
	_screen = DeckbuilderScreen.new()
	_screen.starts_itself = false
	_screen.navigate = func(_scene: String) -> void: pass
	_viewport.add_child(_screen)
	_screen.size = Vector2(1920, 1080)
	_screen.begin(_sample, _sample.deckbox.active())
	_deck = _screen.working_deck()
	await wait_process_frames(3)


func after_each() -> void:
	await wait_process_frames(2)


func test_a_real_click_on_the_satchel_button_opens_the_satchel() -> void:
	await _click(_screen.satchel_button().get_global_rect().get_center())

	assert_true(_screen.satchel().is_open())


## The first click of a double-click outside the Satchel's window closes it. The second is
## still the Satchel's: it does not take the card under the cursor out of the Deck.
func test_a_double_click_that_closes_the_satchel_moves_no_card() -> void:
	await _click(_screen.satchel_button().get_global_rect().get_center())
	var card: DeckbuilderCard = _deck_card_outside(_screen.satchel().window().get_global_rect())
	assert_not_null(card, "A card of the Deck shows beside the Satchel's window.")
	var in_deck: int = _deck.size()
	var on_card: Vector2 = _strip_of(card)

	await _click(on_card)
	assert_false(_screen.satchel().is_open(), "The first click, outside the window, closed it.")
	await _click(on_card, true)

	assert_true(_deck.contains(card))
	assert_eq(_deck.size(), in_deck)

	await _click(on_card)
	await _click(on_card, true)
	assert_false(_deck.contains(card), "A double-click with no window open takes it out as ever.")


## A basic land that took a Mod is a card of the Collection's in no Deck, and stays the Pinned
## card when the Deck changes.
func test_a_modded_basic_land_in_no_deck_stays_pinned() -> void:
	var ancient: Mod = Fixture.word_mod("Ancient")
	_sample.held_mods.add(ancient)
	_sample.held_mods.add(ancient)
	var forest: DeckbuilderCard = await _apply_to_free_forest(ancient)
	assert_false(_deck.contains(forest))
	_screen.right_click_at(Fixture.scroll_to(_screen, forest).get_global_rect().get_center())
	assert_eq(_screen.pinned(), forest)

	_screen.satchel_button().pressed.emit()
	_screen.satchel().show_page(Page.MODS)
	await wait_process_frames(2)
	_screen.satchel().apply_button_of("Ancient").pressed.emit()
	await wait_process_frames(2)
	_choose(forest)
	_window().confirm_button().pressed.emit()
	await wait_process_frames(2)

	assert_eq(forest.mods, [ancient, ancient] as Array[Mod])
	assert_eq(_screen.pinned(), forest)


## Applies [param mod] from the Satchel to the free Forest, closes the Satchel, and gives the
## Forest the Collection took in.
func _apply_to_free_forest(mod: Mod) -> DeckbuilderCard:
	_screen.satchel_button().pressed.emit()
	_screen.satchel().show_page(Page.MODS)
	await wait_process_frames(2)
	_screen.satchel().apply_button_of(mod.name).pressed.emit()
	await wait_process_frames(2)
	_choose(_window().shown_cards().back())
	_window().confirm_button().pressed.emit()
	await wait_process_frames(2)
	_screen.satchel().close()
	await wait_process_frames(2)
	return _sample.collection.cards().back()


func _window() -> CollectionWindow:
	return _screen.satchel().collection_window()


## A left click on [param card] in the Collection Window, wherever its grid is scrolled to.
func _choose(card: DeckbuilderCard) -> void:
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	_window().cell_of(card).gui_input.emit(click)


## A card of the Working Deck whose strip is not under [param window], or null.
func _deck_card_outside(window: Rect2) -> DeckbuilderCard:
	for column: int in WorkingDeck.COLUMN_COUNT:
		for card: DeckbuilderCard in _deck.cards_in(column):
			if not window.grow(8.0).has_point(_strip_of(card)):
				return card
	return null


func _strip_of(card: DeckbuilderCard) -> Vector2:
	return _screen.column_face(card).get_global_rect().position + Vector2(20, 8)


## A left click at [param at], pushed through the viewport; the second of a double-click when
## [param is_double].
func _click(at: Vector2, is_double: bool = false) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	_viewport.push_input(motion)
	await wait_process_frames(2)
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.double_click = pressed and is_double
		click.position = at
		click.global_position = at
		_viewport.push_input(click)
	await wait_process_frames(2)
