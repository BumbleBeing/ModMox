extends GutTest
## "Search your library for a basic land card, reveal it, then shuffle and put that card on
## top.", as Old Thrush says (CR 701.23, engine ADR 0057's fourth addendum): the card found
## stays in the library, which is shuffled, and then it is put on top, the same object
## throughout. Revealed, it is known to both players there. Seek Top is a sorcery costing
## {0} that does it.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")


func test_the_card_found_is_put_on_top_after_the_shuffle() -> void:
	var engine: MmEngine = _hero_main()
	var library_before: int = engine.hero().library.size()
	assert_eq(Scenario.cast_to_search(engine, "Seek Top"), "")
	var search: ChooseCardsInLibraryDecision = engine.pending_decision() as ChooseCardsInLibraryDecision
	var found: int = search.candidate_ids[0]
	var log_before: int = engine.game_state().event_log.size()

	assert_eq(engine.submit([found]), "")

	assert_eq(engine.hero().library.size(), library_before, "It never left the library.")
	assert_eq(engine.hero().library.top().id, found, "The same object, on top.")
	var shuffled_at: int = -1
	var topped_at: int = -1
	var events: Array[MmEvent] = engine.game_state().event_log
	for index: int in range(log_before, events.size()):
		if events[index] is ShuffleEvent:
			shuffled_at = index
		if events[index] is LibraryTopOrderedEvent:
			topped_at = index
	assert_gt(shuffled_at, -1)
	assert_gt(topped_at, shuffled_at, "Shuffled, then put on top.")
	assert_eq(Scenario.moves_with(engine, ZoneChangeEvent.Reason.SEARCH).size(), 0, "No zone change.")


func test_revealed_it_is_known_to_both_players_on_top() -> void:
	var engine: MmEngine = _hero_main()
	assert_eq(Scenario.cast_to_search(engine, "Seek Top"), "")
	var found: int = (engine.pending_decision() as ChooseCardsInLibraryDecision).candidate_ids[0]

	assert_eq(engine.submit([found]), "")

	var top: MmGameObject = engine.hero().library.top()
	assert_true(top.is_known_to(engine.hero().id))
	assert_true(top.is_known_to(engine.villain().id))


func test_it_is_the_next_card_drawn() -> void:
	var engine: MmEngine = _hero_main()
	assert_eq(Scenario.cast_to_search(engine, "Seek Top"), "")
	var found: int = (engine.pending_decision() as ChooseCardsInLibraryDecision).candidate_ids[0]
	var found_card: int = engine.game_state().object(found).card_id
	assert_eq(engine.submit([found]), "")

	assert_eq(Scenario.play_until_step(engine, engine.game_state().game_turn + 2, MmTurn.Step.PRECOMBAT_MAIN), "")

	var hand_cards: Array[int] = []
	for card: MmGameObject in engine.hero().hand.objects():
		hand_cards.append(card.card_id)
	assert_true(hand_cards.has(found_card))


func test_finding_nothing_only_shuffles() -> void:
	var engine: MmEngine = _hero_main()
	assert_eq(Scenario.cast_to_search(engine, "Seek Top"), "")

	assert_eq(engine.submit([]), "")

	assert_eq(Scenario.events_of(engine, LibraryTopOrderedEvent).size(), 0)
	var shuffles: Array[MmEvent] = Scenario.events_of(engine, ShuffleEvent).filter(func(event: MmEvent) -> bool:
		return (event as ShuffleEvent).owner_id == engine.hero().id)
	assert_gt(shuffles.size(), 0, "CR 701.23: the library is shuffled anyway.")


## The Hero's first main phase on Game Turn 1, holding Seek Top, a deck with Forests in it.
func _hero_main() -> MmEngine:
	var seek_top: MmCardDefinition = Scenario.free_seek("Seek Top",
		Scenario.search(Scenario.basic_land_card(), 1, MmZone.Kind.LIBRARY))
	var cards: Array[MmCardDefinition] = Scenario.cycled([seek_top, Scenario.basic_land("Forest"),
		Scenario.creature("Bear", 2, 2), Scenario.basic_land("Forest")])
	var none: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.find_engine(Scenario.setup_with(cards, Scenario.cycled(none)), func(running: MmEngine) -> bool:
		return Scenario.ready_in_main(running, 1, 0, "Seek Top"))
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine
