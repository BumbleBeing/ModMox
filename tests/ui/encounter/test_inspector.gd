extends GutTest
## The Inspector (13h and milestone 16, ADR 0033): a card's Card Face with its Rarity's
## glow, View Original and Reminders side by side under it, and two bordered, titled panels
## that fill the rest, Card Text and State Information, with one Reminders panel in place
## of both while Reminders is pressed. An Emblem and a Potion have a layout of their own.

const ALPHA: String = "res://content/cards/alpha/%s.tres"
const ANGEL: int = 7
const BEARS: int = 8
const ELVES: int = 9
const TWO_PANELS: Array[String] = ["Card Text", "State Information"]

var _inspector: Inspector


func before_each() -> void:
	_inspector = Inspector.new()
	add_child_autofree(_inspector)
	_inspector.size = Vector2(EncounterLayout.SIDEBAR_WIDTH, 1080)


func after_each() -> void:
	await wait_process_frames(2)


func test_it_shows_the_cards_face_as_wide_as_it_can() -> void:
	_inspector.show_card(ANGEL, _look("serra_angel"), null, null, [])

	assert_eq(_inspector.face().title_text().shown_text(), "Serra Angel")
	assert_almost_eq(_inspector.face().size.x, EncounterLayout.SIDEBAR_WIDTH - 2.0 * Inspector.PAD, 0.01)
	assert_eq(_inspector.shown_key(), ANGEL)


# --- The layout (A566 to A568) ----------------------------------------------------------

func test_view_original_and_reminders_stand_side_by_side_under_the_face() -> void:
	_inspector.show_card(BEARS, _look("grizzly_bears"), _look("grizzly_bears"), null, [])
	await wait_process_frames(3)
	var original: Button = _inspector.original_button()
	var reminders: Button = _inspector.reminders_button()

	assert_eq(original.text, "View Original")
	assert_eq(reminders.text, "Reminders")
	assert_true(original.toggle_mode)
	assert_true(reminders.toggle_mode)
	assert_eq(reminders.focus_mode, Control.FOCUS_NONE, "Space still passes priority.")
	assert_almost_eq(original.global_position.y, reminders.global_position.y, 0.5)
	assert_lt(original.global_position.x, reminders.global_position.x, "View Original on the left.")
	assert_almost_eq(original.size.x, reminders.size.x, 1.0, "Each takes half the row.")
	assert_gt(original.global_position.y, _inspector.face().get_global_rect().end.y - 1.0)
	assert_almost_eq(original.global_position.x, _inspector.global_position.x + Inspector.PAD, 1.0)
	assert_almost_eq(reminders.get_global_rect().end.x, _inspector.get_global_rect().end.x - Inspector.PAD, 1.0)


func test_card_text_is_the_printed_rules_text_with_its_symbols_drawn() -> void:
	_inspector.show_card(ELVES, _look("llanowar_elves"), null, null, [])

	assert_eq(_inspector.card_text(), "{T}: Add {G}.")
	assert_eq(_inspector.card_text_label().symbols(), ["t", "g"] as Array[String])

	_inspector.show_card(ANGEL, _look("serra_angel"), null, null, [])
	assert_false(_inspector.card_text().contains("("), "Card Text never has reminder text.")
	assert_string_contains(_inspector.card_text(), "Flying")


func test_the_state_information_is_drawn_as_it_is_given() -> void:
	var states: Array[StateEntry] = [StateEntry.new("Damage", "2 damage is marked on it until end of turn."),
		StateEntry.new("Giant Growth", "It gets +3/+3 until end of turn.")]

	_inspector.show_card(BEARS, _look("grizzly_bears"), null, null, states)

	assert_eq(_inspector.state_texts(), [["Damage", "2 damage is marked on it until end of turn."],
		["Giant Growth", "It gets +3/+3 until end of turn."]])
	assert_null(_none_in(_inspector.panels()[1]))


func test_reminders_puts_one_panel_in_place_of_both_with_each_keyword() -> void:
	_inspector.show_card(ANGEL, _look("serra_angel"), null, null, [])

	_inspector.reminders_button().button_pressed = true
	await wait_process_frames(3)

	assert_eq(_inspector.panel_titles(), ["Reminders"] as Array[String])
	assert_eq(_inspector.reminder_keywords(), ["Flying", "Vigilance"])
	assert_eq(_inspector.reminder_icons().size(), 2)
	assert_eq(_inspector.reminder_icons()[0].texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)
	assert_eq(_inspector.reminder_icons()[0].custom_minimum_size, Vector2(32, 32), "Twice its 16 pixels.")
	var panel: PanelContainer = _inspector.panels()[0]
	assert_almost_eq(panel.get_global_rect().end.y, _inspector.get_global_rect().end.y - Inspector.PAD, 1.0)

	_inspector.reminders_button().button_pressed = false
	assert_eq(_inspector.panel_titles(), TWO_PANELS)


# --- View Original (A574) ---------------------------------------------------------------

func test_view_original_shows_the_original_on_the_face() -> void:
	var pumped: CardLook = _look("grizzly_bears")
	pumped.power = 5
	_inspector.show_card(BEARS, pumped, _look("grizzly_bears"), null, [])
	assert_false(_inspector.original_button().disabled)
	assert_eq(_inspector.shown_look().power, 5)

	_inspector.original_button().button_pressed = true

	assert_eq(_inspector.shown_look().power, 2)
	_inspector.original_button().button_pressed = false
	assert_eq(_inspector.shown_look().power, 5)


func test_view_original_changes_only_the_face() -> void:
	var flying: CardLook = _look("grizzly_bears")
	flying.abilities = [FlyingAbility.new()] as Array[MmAbility]
	flying.rules_text = "Flying"
	var states: Array[StateEntry] = [StateEntry.new("Jump", "It gains flying until end of turn.")]
	_inspector.show_card(BEARS, flying, _look("grizzly_bears"), null, states)

	_inspector.original_button().button_pressed = true

	assert_eq(_inspector.shown_look().abilities.size(), 0, "The face is the Original.")
	assert_eq(_inspector.card_text(), "Flying", "Card Text is the creature as it is now.")
	assert_eq(_inspector.state_texts(), [["Jump", "It gains flying until end of turn."]])
	_inspector.reminders_button().button_pressed = true
	assert_eq(_inspector.reminder_keywords(), ["Flying"], "And so are its Reminders.")


# --- Resetting (A575, A583) -------------------------------------------------------------

# --- The hint (A569, A576) --------------------------------------------------------------

func test_it_takes_the_mouse_so_nothing_under_it_is_clicked() -> void:
	assert_eq(_inspector.mouse_filter, Control.MOUSE_FILTER_STOP)
	assert_eq(_inspector.original_button().focus_mode, Control.FOCUS_NONE, "Space still passes priority.")


# --- Easing -----------------------------------------------------------------------------

func test_the_same_card_changed_is_redrawn_at_once() -> void:
	_inspector.show_card(BEARS, _look("grizzly_bears"), null, null, [], 0.1)
	var pumped: CardLook = _look("grizzly_bears")
	pumped.power = 5

	_inspector.show_card(BEARS, pumped, null, null, [], 0.1)

	assert_eq(_inspector.shown_look().power, 5)


# --- An Emblem and a Potion (A572, A580, A581, A587, A588) ------------------------------

func test_an_emblem_has_its_face_a_full_width_reminders_button_and_one_card_text_panel() -> void:
	_inspector.show_card(BEARS, _emblem_look([]), null, null, [])
	await wait_process_frames(3)

	var face: EmblemFace = _inspector.emblem_face()
	assert_null(_inspector.face())
	assert_null(_inspector.potion_readout())
	assert_almost_eq(face.size.x, EncounterLayout.SIDEBAR_WIDTH - 2.0 * Inspector.PAD, 0.01)
	assert_eq(face.name_text(), "Electromancer's Boon")
	assert_eq(face.type_line_text(), "Emblem")
	assert_false(_inspector.original_button().visible, "An Emblem has no Original.")
	_assert_reminders_spans_the_row()
	assert_eq(_inspector.panel_titles(), ["Card Text"] as Array[String], "No State Information.")
	assert_eq(_inspector.card_text(), "{R}: This emblem deals 3 damage to any target. Activate only once each game.")
	_assert_one_panel_fills_the_rest()


func test_an_emblems_spent_ability_is_marked_used_in_its_card_text() -> void:
	_inspector.show_card(BEARS, _emblem_look([0]), null, null, [])

	assert_eq(_inspector.card_text(),
		"{R}: This emblem deals 3 damage to any target. Activate only once each game." + EmblemFace.USED_SUFFIX)


func test_a_potion_has_its_icon_its_name_its_rarity_and_potion_and_one_card_text_panel() -> void:
	_inspector.show_card(BEARS, _potion_look(), null, MmCardDefinition.Rarity.COMMON, [])
	await wait_process_frames(3)

	var view: PotionReadout = _inspector.potion_readout()
	assert_null(_inspector.face())
	assert_null(_inspector.emblem_face())
	assert_eq(view.name_text(), "Big Gulp")
	assert_eq(view.type_line_text(), "Common Potion")
	assert_false(view.art().is_small(), "The large art: a margin of one art pixel on its plate.")
	assert_eq(view.art().plate_color(), PotionArt.PLATES[MmCardDefinition.Rarity.COMMON])
	assert_eq(view.art().key(), "big_gulp")
	assert_eq(fmod(view.art().icon_rect().size.x, PotionArt.CELLS), 0.0, "A whole number of pixels to each art pixel.")
	assert_eq(view.glow_color(), Inspector.glow_of(MmCardDefinition.Rarity.COMMON))
	for label: Label in view.find_children("*", "Label", true, false):
		assert_false(label.text.contains("Target creature"), "The readout leaves its rules text to Card Text.")
	assert_false(_inspector.original_button().visible, "A Potion has no Original.")
	_assert_reminders_spans_the_row()
	assert_eq(_inspector.panel_titles(), ["Card Text"] as Array[String])
	assert_eq(_inspector.card_text(), "Target creature gets +2/+2 until end of turn.")
	_assert_one_panel_fills_the_rest()


func test_a_card_shown_after_an_emblem_gets_its_card_face_and_both_panels_back() -> void:
	_inspector.show_card(BEARS, _emblem_look([]), null, null, [])

	_inspector.show_card(ANGEL, _look("serra_angel"), _look("serra_angel"), null, [])

	assert_null(_inspector.emblem_face())
	assert_eq(_inspector.face().title_text().shown_text(), "Serra Angel")
	assert_true(_inspector.original_button().visible)
	assert_eq(_inspector.panel_titles(), TWO_PANELS)


# --- helpers ----------------------------------------------------------------------------

func _look(card: String) -> CardLook:
	return CardLook.of_definition(load(ALPHA % card) as MmCardDefinition)


func _emblem_look(spent: Array[int]) -> CardLook:
	return _held_look("res://content/emblems/electromancers_boon.tres", "emblems/electromancers_boon", CardLook.Kind.EMBLEM, spent)


func _potion_look() -> CardLook:
	return _held_look("res://content/potions/big_gulp.tres", "big_gulp", CardLook.Kind.POTION, [])


## The look of the Emblem or Potion authored at [param path], as a view would show it.
func _held_look(path: String, art_key: String, kind: CardLook.Kind, spent: Array[int]) -> CardLook:
	var definition: MmCardDefinition = load(path)
	var seen: MmObjectView = MmObjectView.new()
	seen.name = definition.name
	seen.abilities = definition.abilities
	seen.spent_ability_indexes = spent
	return CardLook.of_held(seen, art_key, kind)


func _assert_reminders_spans_the_row() -> void:
	var button: Button = _inspector.reminders_button()
	assert_true(button.visible)
	assert_almost_eq(button.size.x, EncounterLayout.SIDEBAR_WIDTH - 2.0 * Inspector.PAD, 1.0, "The whole row.")


func _assert_one_panel_fills_the_rest() -> void:
	var panel: PanelContainer = _inspector.panels()[0]
	assert_gt(panel.global_position.y, _inspector.reminders_button().get_global_rect().end.y - 1.0)
	assert_almost_eq(panel.get_global_rect().end.y, _inspector.get_global_rect().end.y - Inspector.PAD, 1.0)


## The dim "None" a panel shows when it has nothing to say, or null.
static func _none_in(panel: PanelContainer) -> Label:
	for label: Label in panel.find_children("*", "Label", true, false):
		if label.text == "None" and label.is_visible_in_tree():
			return label
	return null
