extends GutTest
## A1 to A4 (changed on 2026-12-07, ADR 0029 amended): a Mod is applied from its entry in the
## Satchel, driven by real mouse events. Apply on the entry opens the Collection Window on the
## cards the Mod is applicable to, and after them one free basic land of each type for a Mod
## that accepts lands. A click selects a card and the window's Apply puts the Mod on it, with
## no question after, then the window closes back to the Satchel, even while another copy is
## held. A Mod no card can take opens nothing.

const Page := SatchelEntries.Page
const NoChange: GDScript = preload("res://tests/ui/deckbuilder/support/no_change_modification.gd")
const Sample := preload("res://tests/support/dilemma_sample.gd")
const Walk := preload("res://tests/support/chaos_walk.gd")
const CARDS: String = "res://content/cards/alpha/%s.tres"
const VIOLENT: String = "res://content/mods/violent.tres"
const NOMADS: String = "res://content/mods/nomads.tres"
## The sample Collection, in the order taken in.
const FILES: Array[String] = ["grizzly_bears", "lightning_bolt", "serra_angel", "counterspell"]

var _run: Run
var _viewport: SubViewport
var _map: StageMapScreen
var _cards: Dictionary[String, DeckbuilderCard] = {}
var _violent: Mod
var _nomads: Mod
## A Mod no card can take: it accepts only a land that has a mana cost.
var _hollow: Mod


func before_each() -> void:
	RunFlow.clear()
	_run = Run.debug(4)
	RunFlow.start(_run)
	RunFlow.finish_intro()
	_violent = load(VIOLENT) as Mod
	_nomads = load(NOMADS) as Mod
	_hollow = Mod.new()
	_hollow.name = "Hollow"
	_hollow.card_types = [MmCardTypes.CardType.LAND] as Array[MmCardTypes.CardType]
	_hollow.needs_mana_cost = true
	_hollow.augmentation = [NoChange.new() as MmModification] as Array[MmModification]
	_hold_sample()


func after_each() -> void:
	if _viewport != null and is_instance_valid(_viewport):
		await _move_mouse(Vector2(1910, 1070))
	RunFlow.clear()
	await wait_process_frames(2)


## A1: Apply on a held Mod's entry opens the Collection Window over the Satchel, on exactly the
## Collection's cards the Mod is applicable to.
func test_apply_on_an_entry_offers_the_cards_the_mod_is_applicable_to() -> void:
	await _open_mods_page()

	await _click(_center(_satchel().apply_button_of("Violent")))

	assert_not_null(_window())
	assert_eq(_names(_window().shown_cards()), ["Serra Angel", "Grizzly Bears"] as Array[String],
			"Violent goes on creatures only, and offers no land; they stand in the filter's order.")
	assert_true(_satchel().is_open(), "The Satchel stays open under it.")


## A1: a Mod that accepts lands offers one free basic land of each type after the Collection's
## cards.
func test_a_mod_that_accepts_lands_offers_a_free_basic_land_of_each_type() -> void:
	await _open_mods_page()

	await _click(_center(_satchel().apply_button_of("Nomad's")))

	assert_eq(_names(_window().shown_cards()), ["Plains", "Island", "Swamp", "Mountain", "Forest"] as Array[String])


## A2: a card selected and Apply pressed puts the Mod on it and uses up one copy, with no
## question after, and the window closes back to the Satchel's Mods page even while another
## copy is held.
func test_a_card_selected_and_apply_pressed_puts_the_mod_on_it() -> void:
	await _open_mods_page()
	await _click(_center(_satchel().apply_button_of("Violent")))
	var bears: DeckbuilderCard = _cards["grizzly_bears"]
	assert_true(_window().confirm_button().disabled, "Nothing is applied before a card is selected.")

	await _click(_center(_window().cell_of(bears)))
	assert_eq(bears.mods, [] as Array[Mod], "A click on a card only selects it.")
	assert_eq(_window().selected(), bears)
	await _click(_center(_window().confirm_button()))
	await wait_process_frames(2)

	assert_eq(bears.mods, [_violent] as Array[Mod])
	assert_eq(bears.card_name(), "Violent Grizzly Bears")
	assert_eq(_run.held_mods.count_of(_violent), 1)
	assert_null(_window(), "It closes even while another copy is held.")
	assert_true(_satchel().is_open())
	assert_eq(_satchel().page(), Page.MODS)
	assert_eq(_satchel().entry_of("Violent").title(), "Violent", "One copy is left.")


## A2: the last copy applied takes its entry out of the Satchel.
func test_the_last_copy_applied_takes_its_entry_away() -> void:
	await _open_mods_page()
	await _click(_center(_satchel().apply_button_of("Nomad's")))

	await _click(_center(_window().cell_of(_window().shown_cards()[0])))
	await _click(_center(_window().confirm_button()))
	await wait_process_frames(2)

	assert_eq(_run.held_mods.count_of(_nomads), 0)
	assert_null(_satchel().entry_of("Nomad's"))


## A2: Close applies nothing, whatever was selected.
func test_close_applies_nothing() -> void:
	await _open_mods_page()
	await _click(_center(_satchel().apply_button_of("Violent")))
	await _click(_center(_window().cell_of(_cards["serra_angel"])))

	await _click(_center(_window().close_button()))
	await wait_process_frames(2)

	assert_null(_window())
	assert_eq(_cards["serra_angel"].mods, [] as Array[Mod])
	assert_eq(_run.held_mods.count_of(_violent), 2)
	assert_true(_satchel().is_open())


## A3: a free basic land chosen becomes a Run Card of the Collection, in no Deck.
func test_a_free_basic_land_chosen_joins_the_collection_in_no_deck() -> void:
	await _open_mods_page()
	await _click(_center(_satchel().apply_button_of("Nomad's")))
	var owned_before: int = _run.collection.cards().size()

	await _click(_center(_window().cell_of(_window().shown_cards()[4])))
	await _click(_center(_window().confirm_button()))
	await wait_process_frames(2)

	assert_eq(_run.collection.cards().size(), owned_before + 1)
	var forest: DeckbuilderCard = _run.collection.cards().back()
	assert_eq(forest.card_name(), "Nomad's Forest")
	for deck: Deck in _run.deckbox.decks():
		assert_false(deck.card_ids.has(forest.id), "It is in no Deck until the Hero puts it in one.")
		assert_eq(deck.basic_lands.get("Forest", 0), 3, "The Deck's free Forests are what they were.")


## A3: at the game's pace the window fades out after Apply, and the free basic land's new
## identity troubles nothing while it does.
func test_a_free_basic_land_takes_a_mod_while_the_window_eases() -> void:
	await _open_mods_page()
	_satchel().ease_seconds = 0.2
	var owned_before: int = _run.collection.cards().size()
	await _click(_center(_satchel().apply_button_of("Nomad's")))
	await wait_seconds(0.4)

	await _click(_center(_window().cell_of(_window().shown_cards()[4])))
	await _click(_center(_window().confirm_button()))
	await wait_seconds(0.4)

	assert_null(_window())
	assert_eq(_run.collection.cards().size(), owned_before + 1)
	assert_eq(_run.collection.cards().back().card_name(), "Nomad's Forest")


## A4: an entry whose Mod no card can take opens nothing.
func test_an_entry_whose_mod_no_card_can_take_opens_nothing() -> void:
	await _open_mods_page()
	var apply: Button = _satchel().apply_button_of("Hollow")
	assert_true(apply.disabled)

	await _click(_center(apply))

	assert_null(_window())


## A2: a Mod applied leaves another Mod's Apply off once no card can take that one either.
func test_a_mod_applied_turns_off_another_that_no_card_can_take_any_more() -> void:
	# Serra Angel and the Bears each have one Mod Slot left, and Violent is held twice.
	for card: String in ["grizzly_bears", "serra_angel"]:
		_cards[card].attach(_nomads)
		_cards[card].attach(_nomads)
	_run.held_mods.add(load("res://content/mods/alert.tres") as Mod)
	await _open_mods_page()
	var alert: Mod = load("res://content/mods/alert.tres") as Mod
	var could: bool = _run.held_mods.has_candidates(alert, _run.collection, _run.basic_lands)
	assert_eq(_satchel().apply_button_of("Alert").disabled, not could)

	for card: String in ["grizzly_bears", "serra_angel"]:
		await _click(_center(_satchel().apply_button_of("Violent")))
		await _click(_center(_window().cell_of(_cards[card])))
		await _click(_center(_window().confirm_button()))
		await wait_process_frames(2)

	assert_null(_satchel().entry_of("Violent"))
	assert_eq(_satchel().apply_button_of("Alert").disabled,
			not _run.held_mods.has_candidates(alert, _run.collection, _run.basic_lands))


## ADR 0110: at a Chaos Node whose Dilemma is unanswered, where the Deckbox is shut, no entry's
## Apply can be pressed and nothing opens, though some card could take the Mod.
func test_no_mod_is_applied_at_a_chaos_node_until_its_dilemma_is_answered() -> void:
	var run: Run = Walk.at_chaos([Sample.dilemma("Locked", [Sample.choice("Go on")])])
	run.held_mods = HeldMods.new()
	run.held_mods.add(_nomads)
	assert_true(run.held_mods.has_candidates(_nomads, run.collection, run.basic_lands))
	var host: Control = Control.new()
	add_child_autofree(host)
	host.size = Vector2(1920, 1080)
	var satchel: SatchelWindow = SatchelWindow.over(host, run)
	satchel.open()
	satchel.show_page(Page.MODS)
	await wait_process_frames(2)

	assert_true(satchel.apply_button_of("Nomad's").disabled)
	satchel.open_apply(_nomads)
	assert_null(satchel.collection_window())

	assert_eq(run.choose(0), "")
	satchel.show_page(Page.MODS)
	await wait_process_frames(2)
	assert_false(satchel.apply_button_of("Nomad's").disabled, "Once the Choice is made, it is applied as anywhere.")


## A Collection of four cards, a Deck holding two of them and three free Forests, and three
## kinds of Mod held: Violent twice, Nomad's once and Hollow once.
func _hold_sample() -> void:
	_run.collection = Collection.new()
	_run.deckbox = Deckbox.new()
	_run.held_mods = HeldMods.new()
	_cards.clear()
	for file: String in FILES:
		var run_card: MmRunCard = MmRunCard.new()
		run_card.base = load(CARDS % file) as MmCardDefinition
		_cards[file] = _run.collection.add(run_card)
	var deck: Deck = Deck.new()
	deck.name = "Aggro"
	deck.card_ids = [_cards["grizzly_bears"].id, _cards["lightning_bolt"].id] as Array[int]
	deck.basic_lands = {"Forest": 3} as Dictionary[String, int]
	_run.deckbox.put(deck)
	_run.deckbox.set_active(deck)
	for mod: Mod in [_violent, _violent, _nomads, _hollow]:
		_run.held_mods.add(mod)


## The Stage Map in a viewport of its own, with the Satchel opened from the Run Bar on its
## Mods page.
func _open_mods_page() -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(StageMapLayout.SCREEN)
	_viewport.gui_disable_input = false
	add_child_autofree(_viewport)
	_map = StageMapScreen.new()
	_map.starts_itself = false
	_map.navigate = func(_scene: String) -> void: pass
	_viewport.add_child(_map)
	_map.size = StageMapLayout.SCREEN
	_map.set_process(false)
	_map.begin(_run)
	await wait_process_frames(3)
	await _click(_center(_map.run_bar().button(RunBar.SATCHEL)))
	assert_true(_satchel().is_open())
	_satchel().show_page(Page.MODS)
	await wait_process_frames(3)


func _satchel() -> SatchelWindow:
	return _map.satchel()


func _window() -> CollectionWindow:
	return _satchel().collection_window()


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


func _click(at: Vector2) -> void:
	await _move_mouse(at)
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = at
		click.global_position = at
		_viewport.push_input(click)
	await wait_process_frames(2)


func _center(control: Control) -> Vector2:
	assert_not_null(control)
	return control.get_global_rect().get_center()
