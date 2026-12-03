extends GutTest
## "A card with the same original name as another creature you control", as Pattern Matcher
## says (CR 201.2): a SameNameFilter matches a card whose name is that of something its
## Selection finds, each going by the name a printed "named" matches, its Original's (ADR
## 0004's addendum). Seek Match
## is a sorcery costing {0}: "Search your library for a card with the same name as a creature
## you control, reveal it, put it into your hand, then shuffle." Matcher is a 3/3 costing {0}:
## "When this creature enters, search your library for a card with the same name as another
## creature you control, reveal it, put it into your hand, then shuffle."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")


func test_with_a_bear_out_the_search_finds_only_bears() -> void:
	var engine: MmEngine = Scenario.hero_main([Scenario.creature("Bear", 2, 2)], [_seek_match(), Scenario.creature("Wolf", 2, 2)])
	assert_not_null(engine, "No seed gave the needed hand.")

	assert_eq(Scenario.cast_to_search(engine, "Seek Match"), "")

	var search: ChooseCardsInLibraryDecision = engine.pending_decision() as ChooseCardsInLibraryDecision
	assert_gt(search.candidate_ids.size(), 0)
	for candidate: int in search.candidate_ids:
		assert_eq(engine.game_state().object(candidate).definition.name, "Bear")


func test_with_no_creature_out_the_search_finds_nothing() -> void:
	var engine: MmEngine = Scenario.hero_main([], [_seek_match(), Scenario.creature("Bear", 2, 2)])
	assert_not_null(engine, "No seed gave the needed hand.")

	assert_eq(Scenario.cast_to_search(engine, "Seek Match"), "")

	assert_eq((engine.pending_decision() as ChooseCardsInLibraryDecision).candidate_ids.size(), 0)


func test_another_creature_is_never_the_matcher_itself() -> void:
	var engine: MmEngine = Scenario.hero_main([], [_matcher()])
	assert_not_null(engine, "No seed gave the needed hand.")

	assert_eq(Scenario.cast_to_search(engine, "Matcher"), "")

	assert_eq((engine.pending_decision() as ChooseCardsInLibraryDecision).candidate_ids.size(), 0,
		"Its library holds Matchers, but no other Matcher is out.")


func test_with_another_matcher_out_it_finds_a_matcher() -> void:
	var engine: MmEngine = Scenario.hero_main([_matcher()], [_matcher()])
	assert_not_null(engine, "No seed gave the needed hand.")

	assert_eq(Scenario.cast_to_search(engine, "Matcher"), "")

	var search: ChooseCardsInLibraryDecision = engine.pending_decision() as ChooseCardsInLibraryDecision
	assert_gt(search.candidate_ids.size(), 0)
	for candidate: int in search.candidate_ids:
		assert_eq(engine.game_state().object(candidate).definition.name, "Matcher")


func test_a_card_with_another_name_never_matches() -> void:
	var engine: MmEngine = Scenario.hero_main([Scenario.creature("Bear", 2, 2)], [Scenario.creature("Wolf", 2, 2)])
	assert_not_null(engine, "No seed gave the needed hand.")
	var wolf: int = Scenario.card_in_hand(engine, engine.hero(), "Wolf")
	var context: MmEffectContext = MmEffectContext.new(engine.hero().id, 0)

	assert_false(_same_name_as(_creature_you_control()).matches(engine.game_state(), MmReference.to_object(wolf), context))


func test_a_card_renamed_by_a_mod_matches_by_its_original_name() -> void:
	# Every other Bear in the Hero's deck is renamed Violent Bear by a Modification; each
	# goes by its Original's name, Bear, whichever kind is on the battlefield.
	var bears: Array[MmCardDefinition] = [Scenario.creature("Bear", 2, 2)]
	var hand: Array[MmCardDefinition] = [_seek_match()]
	var no_cards: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(bears, no_cards, hand)
	var renaming: bool = false
	for run_card: MmRunCard in setup.hero.deck:
		if run_card.base.name == "Bear":
			if renaming:
				var rename: ChangeNameModification = ChangeNameModification.new()
				rename.new_name = "Violent Bear"
				run_card.modifications.append(rename)
			renaming = not renaming
	var engine: MmEngine = Scenario.permanents_ready_with(setup, bears, no_cards, hand, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")

	assert_eq(Scenario.cast_to_search(engine, "Seek Match"), "")

	var names: Dictionary[String, bool] = {}
	for candidate: int in (engine.pending_decision() as ChooseCardsInLibraryDecision).candidate_ids:
		names[engine.game_state().characteristics_of(engine.game_state().object(candidate)).name] = true
	var found: Array = names.keys()
	found.sort()
	assert_eq(found, ["Bear", "Violent Bear"], "Bears and Violent Bears alike: both were originally named Bear.")


# --- Helpers ---------------------------------------------------------------------------


func _seek_match() -> MmCardDefinition:
	return Scenario.free_seek("Seek Match", Scenario.search(_same_name_as(_creature_you_control())))


func _matcher() -> MmCardDefinition:
	var another: MmFilter = Scenario.all_of([_creature_you_control(), Scenario.is_not(IsSourceFilter.new())])
	var search: Array[MmEffect] = [Scenario.search(_same_name_as(another))]
	return Scenario.creature("Matcher", 3, 3, [Scenario.triggered(Scenario.enters(IsSourceFilter.new()), search)])


func _creature_you_control() -> MmFilter:
	return Scenario.all_of([Scenario.of_type(MmCardTypes.CardType.CREATURE), ControlledByFilter.new()])


func _same_name_as(filter: MmFilter) -> SameNameFilter:
	var each: EachSelection = EachSelection.new()
	each.filter = filter
	var same: SameNameFilter = SameNameFilter.new()
	same.selection = each
	return same
