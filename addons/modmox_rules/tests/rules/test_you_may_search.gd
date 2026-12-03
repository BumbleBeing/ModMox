extends GutTest
## "You may search your library for ...", as Ondu Giant, Old Thrush and Pattern Matcher say
## (CR 603.5, 701.23, engine ADR 0057's fifth addendum): a MayEffect holding a
## SearchLibraryEffect asks yes or no first, and only on yes the search's own choice. No
## searches nothing and shuffles nothing. Seeker is a 1/1 costing {0} whose "When this
## creature enters" holds such a search.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const YES: int = ChooseYesOrNoDecision.Choice.YES
const NO: int = ChooseYesOrNoDecision.Choice.NO


func test_yes_asks_the_search_and_finds_the_card_for_the_hand() -> void:
	var engine: MmEngine = _seeker_asking(MmZone.Kind.HAND)
	var hand: int = engine.hero().hand.size()

	assert_eq(engine.submit(YES), "")

	var search: ChooseCardsInLibraryDecision = engine.pending_decision() as ChooseCardsInLibraryDecision
	assert_not_null(search, "Yes asks the search's own choice.")
	assert_eq(engine.submit([search.candidate_ids[0]]), "")
	assert_eq(engine.hero().hand.size(), hand + 1)


func test_yes_puts_the_card_found_on_top() -> void:
	var engine: MmEngine = _seeker_asking(MmZone.Kind.LIBRARY)
	assert_eq(engine.submit(YES), "")
	var found: int = (engine.pending_decision() as ChooseCardsInLibraryDecision).candidate_ids[0]

	assert_eq(engine.submit([found]), "")

	assert_eq(engine.hero().library.top().id, found, "Old Thrush's: shuffled, then on top.")


func test_yes_puts_the_land_found_onto_the_battlefield_tapped() -> void:
	var engine: MmEngine = _seeker_asking(MmZone.Kind.BATTLEFIELD, true)
	assert_eq(engine.submit(YES), "")
	var search: ChooseCardsInLibraryDecision = engine.pending_decision() as ChooseCardsInLibraryDecision
	var found_card: int = engine.game_state().object(search.candidate_ids[0]).card_id

	assert_eq(engine.submit([search.candidate_ids[0]]), "")

	var arrived: MmGameObject = null
	for permanent: MmGameObject in engine.game_state().battlefield.objects():
		if permanent.card_id == found_card:
			arrived = permanent
	assert_not_null(arrived, "Ondu Giant's: onto the battlefield.")
	assert_true(arrived.is_tapped, "Tapped.")


func test_no_searches_nothing_and_shuffles_nothing() -> void:
	var engine: MmEngine = _seeker_asking(MmZone.Kind.HAND)
	var shuffles: int = _shuffles_of(engine, engine.hero().id)

	assert_eq(engine.submit(NO), "")

	assert_false(engine.pending_decision() is ChooseCardsInLibraryDecision)
	assert_eq(_shuffles_of(engine, engine.hero().id), shuffles, "CR 701.23: no search, so no shuffle.")


# --- Helpers ---------------------------------------------------------------------------


## The Hero's Seeker, cast on Game Turn 1, its "you may" asked. Its search finds a basic land
## card and puts it into [param destination], tapped with [param tapped].
func _seeker_asking(destination: MmZone.Kind, tapped: bool = false) -> MmEngine:
	var may: MayEffect = MayEffect.new()
	may.effect = Scenario.search(Scenario.basic_land_card(), 1, destination, true, tapped)
	var enters: Array[MmEffect] = [may]
	var seeker: MmCardDefinition = Scenario.creature("Seeker", 1, 1,
		[Scenario.triggered(Scenario.enters(IsSourceFilter.new()), enters)])
	var cards: Array[MmCardDefinition] = Scenario.cycled([seeker, Scenario.basic_land("Forest"),
		Scenario.creature("Bear", 2, 2)])
	var none: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.find_engine(Scenario.setup_with(cards, Scenario.cycled(none)), func(running: MmEngine) -> bool:
		return Scenario.ready_in_main(running, 1, 0, "Seeker"))
	assert_not_null(engine, "No seed gave the needed hand.")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Seeker")), "")
	assert_eq(Scenario.autoplay(engine, func(running: MmEngine) -> bool:
		return running.pending_decision() is ChooseYesOrNoDecision), "")
	return engine


func _shuffles_of(engine: MmEngine, player_id: int) -> int:
	return Scenario.events_of(engine, ShuffleEvent).filter(func(event: MmEvent) -> bool:
		return (event as ShuffleEvent).owner_id == player_id).size()
