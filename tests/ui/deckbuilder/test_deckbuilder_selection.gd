extends GutTest
## Selecting a card with a right-click, reading cards in the inspector, and the Mod Slots
## drawn on the faces.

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


func test_a_right_click_selects_a_card_and_holds_it_in_the_inspector() -> void:
	var lions: DeckbuilderCard = _spare("Savannah Lions")

	_screen.right_click_at(_in_collection(lions))
	_screen.drag_to(OUTSIDE)

	assert_eq(_screen.selected(), lions)
	assert_eq(_screen.inspected(), lions)
	assert_eq(_screen.inspector_face().title_text().shown_text(), "Savannah Lions")
	assert_true(_screen.is_ringed(_screen.collection_face(lions)))
	assert_false(_deck.contains(lions), "A right-click moves nothing.")
	assert_null(_screen.held_face())


func test_only_one_card_is_selected_at_a_time() -> void:
	var lions: DeckbuilderCard = _spare("Savannah Lions")
	var bolt: DeckbuilderCard = _deck.cards_in(1)[1]
	_screen.right_click_at(_in_collection(lions))

	_screen.right_click_at(_strip_of(bolt))

	assert_eq(_screen.selected(), bolt)
	assert_false(_screen.is_ringed(_screen.collection_face(lions)))


func test_a_second_right_click_a_right_click_on_nothing_and_escape_each_let_go() -> void:
	var lions: DeckbuilderCard = _spare("Savannah Lions")
	var on_lions: Vector2 = _in_collection(lions)

	_screen.right_click_at(on_lions)
	_screen.right_click_at(on_lions)
	assert_null(_screen.selected(), "A second right-click on it.")
	assert_false(_screen.is_ringed(_screen.collection_face(lions)))

	_screen.right_click_at(on_lions)
	_screen.right_click_at(OUTSIDE)
	assert_null(_screen.selected(), "A right-click on empty space.")

	_screen.right_click_at(on_lions)
	var escape: InputEventKey = InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	_screen._input(escape)
	assert_null(_screen.selected(), "Escape.")


func test_real_right_clicks_select() -> void:
	var lions: DeckbuilderCard = _spare("Savannah Lions")
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	click.position = _in_collection(lions)

	_screen._input(click)

	assert_eq(_screen.selected(), lions)
	assert_null(_screen.held_face())


func test_the_inspector_shows_the_card_under_the_cursor_only_while_none_is_selected() -> void:
	var lions: DeckbuilderCard = _spare("Savannah Lions")
	var bolt: DeckbuilderCard = _deck.cards_in(1)[1]

	_screen.drag_to(_strip_of(bolt))
	assert_eq(_screen.inspected(), bolt, "With nothing selected, hovering is enough.")
	assert_eq(_screen.inspector_face().title_text().shown_text(), "Lightning Bolt")

	_screen.drag_to(OUTSIDE)
	assert_null(_screen.inspected())
	assert_null(_screen.inspector_face())

	_screen.right_click_at(_in_collection(lions))
	_screen.drag_to(_strip_of(bolt))
	assert_eq(_screen.inspected(), lions, "A selected card holds the inspector.")
	assert_eq(_screen.inspector_face().title_text().shown_text(), "Savannah Lions")
	assert_eq(_screen.selected(), lions)

	_screen.right_click_at(_in_collection(lions))
	assert_null(_screen.selected(), "A second right-click lets it go.")
	_screen.drag_to(_strip_of(bolt))
	assert_eq(_screen.inspector_face().title_text().shown_text(), "Lightning Bolt", "And hovering shows cards again.")


func test_apply_a_mod_is_for_the_selected_card_while_it_has_an_empty_mod_slot_and_a_mod_fits() -> void:
	var lions: DeckbuilderCard = _spare("Savannah Lions")
	var full_bolt: DeckbuilderCard = _modded("Lightning Bolt", 3)

	_screen.drag_to(_in_collection(lions))
	assert_true(_screen.apply_mod_button().disabled, "Only hovered, it is not selected.")

	_screen.right_click_at(_in_collection(lions))
	assert_false(_screen.apply_mod_button().disabled)

	_screen.right_click_at(_strip_of(full_bolt))
	_screen.drag_to(OUTSIDE)
	assert_eq(_screen.selected(), full_bolt)
	assert_true(_screen.apply_mod_button().disabled, "All three Mod Slots are filled.")

	var forest: DeckbuilderCard = _deck.cards_in(WorkingDeck.LANDS_COLUMN)[0]
	_screen.right_click_at(_strip_of(forest))
	_screen.drag_to(OUTSIDE)
	assert_true(_screen.apply_mod_button().disabled, "No held Mod fits a land.")


func test_a_selected_basic_land_that_leaves_the_deck_is_let_go() -> void:
	var forest: DeckbuilderCard = _deck.cards_in(WorkingDeck.LANDS_COLUMN)[0]
	_screen.right_click_at(_strip_of(forest))

	_screen.double_click_at(_strip_of(forest))

	assert_null(_screen.selected())


func test_a_selected_collection_card_stays_selected_when_it_leaves_the_deck() -> void:
	var bolt: DeckbuilderCard = _deck.cards_in(1)[1]
	_screen.right_click_at(_strip_of(bolt))

	_screen.double_click_at(_strip_of(bolt))

	assert_eq(_screen.selected(), bolt)
	assert_true(_screen.is_ringed(_screen.collection_face(bolt)))


func test_mod_slots_are_filled_in_the_order_earned_green_for_a_mod_and_red_for_a_hex() -> void:
	assert_eq(ModSlotRow.slots_of(_modded("Lightning Bolt", 3)), [
		ModSlotRow.Slot.MOD, ModSlotRow.Slot.MOD, ModSlotRow.Slot.MOD,
	] as Array[ModSlotRow.Slot])
	assert_eq(ModSlotRow.slots_of(_modded("Craw Wurm", 1)), [
		ModSlotRow.Slot.HEX, ModSlotRow.Slot.EMPTY, ModSlotRow.Slot.EMPTY,
	] as Array[ModSlotRow.Slot])
	assert_eq(ModSlotRow.slots_of(_spare("Savannah Lions")), [
		ModSlotRow.Slot.EMPTY, ModSlotRow.Slot.EMPTY, ModSlotRow.Slot.EMPTY,
	] as Array[ModSlotRow.Slot])
	assert_eq(ModSlotRow.slots_of(_deck.cards_in(WorkingDeck.LANDS_COLUMN)[0]), [
		ModSlotRow.Slot.EMPTY, ModSlotRow.Slot.EMPTY, ModSlotRow.Slot.EMPTY,
	] as Array[ModSlotRow.Slot], "A basic land has Mod Slots too.")
	assert_ne(ModSlotRow.color_of(ModSlotRow.Slot.MOD), ModSlotRow.color_of(ModSlotRow.Slot.HEX))


func _strip_of(card: DeckbuilderCard) -> Vector2:
	return _screen.column_face(card).global_position + Vector2(40, 8)


## Where [param card] shows in the Collection pane, scrolled into view first.
func _in_collection(card: DeckbuilderCard) -> Vector2:
	return Fixture.scroll_to(_screen, card).get_global_rect().get_center()


## A plain copy of the card named [param card_name] that is not in the Deck.
func _spare(card_name: String) -> DeckbuilderCard:
	for card: DeckbuilderCard in _sample.collection.cards():
		if card.run_card.base.name == card_name and card.mods.is_empty() and not _deck.contains(card):
			return card
	return null


## The copy of the card whose base is named [param card_name] that has [param mods] Mods.
func _modded(card_name: String, mods: int) -> DeckbuilderCard:
	for card: DeckbuilderCard in _sample.collection.cards():
		if card.run_card.base.name == card_name and card.mods.size() == mods:
			return card
	return null


func test_modify_opens_the_mod_pop_up_for_the_selected_card() -> void:
	var lions: DeckbuilderCard = _spare("Savannah Lions")
	_screen.right_click_at(_in_collection(lions))

	_screen.apply_mod_button().pressed.emit()

	assert_not_null(_screen.modify_window())
	assert_eq(_screen.modify_window().before_face().title_text().shown_text(), "Savannah Lions")
	assert_eq(_screen.modify_window().z_index, 10, "Over everything, a raised card included.")


func test_nothing_behind_the_pop_up_takes_clicks_and_escape_closes_it() -> void:
	var lions: DeckbuilderCard = _spare("Savannah Lions")
	_screen.right_click_at(_in_collection(lions))
	_screen.apply_mod_button().pressed.emit()

	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	click.position = _strip_of(_deck.cards_in(1)[0])
	_screen._input(click)
	assert_eq(_screen.selected(), lions)

	var escape: InputEventKey = InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	_screen._input(escape)
	assert_null(_screen.modify_window())
	assert_eq(_screen.selected(), lions, "Escape closed the window and left the selection.")


func test_applying_a_mod_uses_it_up_and_changes_the_card_everywhere_at_once() -> void:
	var bears: DeckbuilderCard = _deck.cards_in(2)[2]
	assert_eq(DeckbuilderLooks.look_of(bears).name, "Grizzly Bears")
	assert_eq(bears.mods.size(), 0)
	var ember: Mod = _held("Ember")
	var held_before: int = _sample.held_mods.count_of(ember)
	_screen.right_click_at(_strip_of(bears))
	_screen.drag_to(OUTSIDE)
	_screen.apply_mod_button().pressed.emit()

	_screen.modify_window().choose(ember)
	_screen.modify_window().button("apply").pressed.emit()
	_screen.modify_window().button("yes").pressed.emit()

	assert_null(_screen.modify_window())
	assert_eq(bears.mods, [ember] as Array[Mod])
	assert_eq(_sample.held_mods.count_of(ember), held_before - 1)
	assert_eq(bears.mana_value(), 3)
	assert_eq(_deck.column_of(bears), 2, "It stays in the column it was in.")
	assert_false(_deck.has_unsaved_changes(), "Applying a Mod has nothing to do with saving.")
	for face: CardFace in [_screen.column_face(bears), _screen.collection_face(bears), _screen.inspector_face()]:
		assert_eq(face.get_parent() != null, true)
	assert_eq(_screen.mod_slots_on(_screen.column_face(bears)).slots()[0], ModSlotRow.Slot.MOD)
	assert_eq(_screen.mod_slots_on(_screen.collection_face(bears)).slots()[0], ModSlotRow.Slot.MOD)
	assert_true(_screen.is_ringed(_screen.column_face(bears)), "It is still selected.")
	assert_almost_eq(_screen.column_face(bears).position.y, _screen.layout().fan_offset(2), 0.01)
	await wait_process_frames(2)


func test_closing_the_pop_up_applies_nothing() -> void:
	var lions: DeckbuilderCard = _spare("Savannah Lions")
	_screen.right_click_at(_in_collection(lions))
	_screen.apply_mod_button().pressed.emit()
	_screen.modify_window().choose(_held("Ember"))

	_screen.modify_window().button("cancel").pressed.emit()
	_screen.modify_window().button("close").pressed.emit()

	assert_null(_screen.modify_window())
	assert_eq(lions.mods.size(), 0)
	assert_eq(_sample.held_mods.count_of(_held("Ember")), 2)


func test_apply_a_mod_goes_gray_when_the_last_mod_slot_is_filled() -> void:
	var two: DeckbuilderCard = _spare("Savannah Lions")
	two.attach(_held("Moss"))
	two.attach(_held("Tide"))
	_screen.right_click_at(_in_collection(two))
	_screen.apply_mod_button().pressed.emit()

	_screen.modify_window().choose(_held("Ember"))
	_screen.modify_window().button("apply").pressed.emit()
	_screen.modify_window().button("yes").pressed.emit()
	_screen.drag_to(OUTSIDE)

	assert_eq(two.mods.size(), 3)
	assert_true(_screen.apply_mod_button().disabled)
	_screen.open_modify_window()
	assert_null(_screen.modify_window())
	await wait_process_frames(2)


func test_the_inspector_has_two_panels_and_reminders_takes_their_place_while_pressed() -> void:
	var titles: Array[String] = ["Card Text", "Mods"]
	var fixture: Fixture = Fixture.new()
	var inspector: DeckbuilderInspector = DeckbuilderInspector.new()
	add_child_autofree(inspector)
	assert_eq(inspector.panel_titles(), titles)
	assert_null(inspector.face(), "No card yet.")

	inspector.show_card(fixture.own("grizzly_bears"), 400.0)
	assert_eq(inspector.panel_titles(), titles, "The panels are drawn whatever the card has.")
	assert_eq(inspector.card_text(), DeckbuilderInspector.NONE, "A vanilla creature has no text.")
	assert_eq(inspector.reminder_keywords(), [] as Array[String])
	assert_eq(inspector.mod_names(), [] as Array[String])

	inspector.show_card(fixture.own("serra_angel"), 400.0)
	await wait_process_frames(2)
	assert_false(inspector.card_text().contains("("), "Card Text never has reminder text.")
	assert_string_contains(inspector.card_text(), "Flying")
	var button: Button = inspector.reminders_button()
	assert_eq(button.text, "Reminders")
	assert_true(button.toggle_mode)
	assert_almost_eq(button.global_position.y, inspector.original_button().global_position.y, 0.5, "Beside View Original.")

	button.button_pressed = true
	assert_eq(inspector.panel_titles(), ["Reminders"] as Array[String])
	assert_eq(inspector.reminder_keywords(), ["Flying", "Vigilance"] as Array[String])
	button.button_pressed = false
	assert_eq(inspector.panel_titles(), titles)

	inspector.show_card(null, 400.0)
	assert_null(inspector.face())


func test_the_mods_panel_lists_each_mod_by_name_in_slot_order() -> void:
	var bolt: DeckbuilderCard = _modded("Lightning Bolt", 3)
	_screen.right_click_at(_strip_of(bolt))
	_screen.drag_to(OUTSIDE)

	assert_eq(_screen.inspector().mod_names(), ["Ember", "Moss", "Tide"] as Array[String])
	assert_eq(_screen.inspector_face().title_text().shown_text(), "Ember Moss Tide Lightning Bolt")


func test_apply_a_mod_is_gray_when_no_held_mod_fits_the_card() -> void:
	var forest: DeckbuilderCard = _deck.cards_in(WorkingDeck.LANDS_COLUMN)[0]
	_screen.right_click_at(_strip_of(forest))
	_screen.drag_to(OUTSIDE)
	assert_true(_screen.apply_mod_button().disabled, "Only Mods that need a mana cost are held.")

	_sample.held_mods.add(Fixture.word_mod("Ancient"))
	_screen.drag_to(OUTSIDE)
	assert_false(_screen.apply_mod_button().disabled)


func test_a_basic_lands_first_mod_puts_it_in_the_collection_and_off_its_lands_button() -> void:
	var forest: DeckbuilderCard = _deck.cards_in(WorkingDeck.LANDS_COLUMN)[0]
	var ancient: Mod = Fixture.word_mod("Ancient")
	_sample.held_mods.add(ancient)
	var forests: int = _deck.basic_land_count("Forest")
	var owned: int = _sample.collection.cards().size()
	_screen.right_click_at(_strip_of(forest))
	_screen.drag_to(OUTSIDE)
	await wait_process_frames(2)
	_screen.apply_mod_button().pressed.emit()

	_screen.modify_window().choose(ancient)
	_screen.modify_window().button("apply").pressed.emit()
	_screen.modify_window().button("yes").pressed.emit()
	await wait_process_frames(2)

	assert_eq(DeckbuilderLooks.look_of(forest).name, "Ancient Forest")
	assert_eq(_sample.collection.cards().size(), owned + 1)
	assert_true(_deck.contains(forest), "It stays in the Deck.")
	assert_eq(_deck.basic_land_count("Forest"), forests - 1)
	assert_eq(_screen.land_count_label("Forest").text, str(forests - 1))
	assert_not_null(_screen.collection_face(forest), "It shows in the Collection from now on.")
	assert_eq(_screen.column_face(forest).title_text().shown_text(), "Ancient Forest")
	assert_eq(_screen.selected(), forest)
	assert_true(_screen.is_ringed(_screen.column_face(forest)), "It is still selected.")


## The held Mod named [param mod_name].
func _held(mod_name: String) -> Mod:
	for mod: Mod in _sample.held_mods.kinds():
		if mod.name == mod_name:
			return mod
	return null
