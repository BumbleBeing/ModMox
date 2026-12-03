extends GutTest
## "Untap up to two lands", as Cloud of Faeries says (CR 608.2d, engine ADR 0014's sixth
## addendum): an UntapEffect whose ChosenSelection has a [member ChosenSelection.most] of 2
## asks, as it resolves, for any number of lands up to two, none included, as a
## ChoosePermanentsDecision of purpose UNTAP. Cloud is a 1/1 costing {2}: "When this creature
## enters, untap up to two lands."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")


func test_the_two_lands_tapped_to_cast_it_are_untapped() -> void:
	var engine: MmEngine = _hero_main()
	var tapped: Array[int] = _cast_cloud(engine)
	assert_eq(tapped.size(), 2, "Its {2} was paid with two lands.")

	var pick: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision
	assert_not_null(pick, "Which lands.")
	assert_eq(pick.purpose, ChoosePermanentsDecision.Purpose.UNTAP)
	assert_eq(pick.count, 2)
	assert_eq(pick.least, 0, "Up to two: none will do.")
	assert_true(pick.is_for_effect, "Asked as it resolves; never taken back.")
	assert_eq(engine.submit(tapped), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	for land: int in tapped:
		assert_false(engine.game_state().object(land).is_tapped)


func test_one_land_chosen_is_the_only_one_untapped() -> void:
	var engine: MmEngine = _hero_main()
	var tapped: Array[int] = _cast_cloud(engine)

	assert_eq(engine.submit([tapped[1]]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_true(engine.game_state().object(tapped[0]).is_tapped)
	assert_false(engine.game_state().object(tapped[1]).is_tapped)


func test_none_chosen_untaps_nothing() -> void:
	var engine: MmEngine = _hero_main()
	var tapped: Array[int] = _cast_cloud(engine)

	assert_eq(engine.submit([]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	for land: int in tapped:
		assert_true(engine.game_state().object(land).is_tapped)


func test_only_lands_are_offered_and_three_are_too_many() -> void:
	var engine: MmEngine = _hero_main()
	_cast_cloud(engine)

	var pick: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision
	assert_gt(pick.candidate_ids.size(), 2)
	for candidate: int in pick.candidate_ids:
		var characteristics: MmCharacteristics = engine.game_state().characteristics_of(engine.game_state().object(candidate))
		assert_true(characteristics.has_card_type(MmCardTypes.CardType.LAND), "Not the Cloud, nor any creature.")
	var before: String = engine.fingerprint()
	assert_ne(engine.submit(pick.candidate_ids.slice(0, 3)), "")
	assert_eq(engine.fingerprint(), before)
	assert_ne(engine.submit([pick.candidate_ids[0], pick.candidate_ids[0]]), "", "Not one land twice.")


func test_with_no_land_to_choose_nothing_is_asked() -> void:
	# A ChosenSelection with nothing to choose from chooses nothing, at once (CR 608.2d).
	var nothing: ChosenSelection = _up_to_two_lands()
	nothing.filter = _never()
	var engine: MmEngine = _hero_main(_cloud(nothing))
	_cast_cloud(engine)

	assert_false(engine.pending_decision() is ChoosePermanentsDecision)
	assert_eq(Scenario.resolve_stack(engine), "")


# --- Helpers ---------------------------------------------------------------------------


## "Up to two lands".
func _up_to_two_lands() -> ChosenSelection:
	var lands: ChosenSelection = ChosenSelection.new()
	lands.filter = Scenario.of_type(MmCardTypes.CardType.LAND)
	lands.most = 2
	return lands


## A filter nothing matches: a land that is no land.
func _never() -> AllOfFilter:
	var no_land: NotFilter = NotFilter.new()
	no_land.filter = Scenario.of_type(MmCardTypes.CardType.LAND)
	var both: AllOfFilter = AllOfFilter.new()
	both.filters = [Scenario.of_type(MmCardTypes.CardType.LAND), no_land]
	return both


## A 1/1 costing {2}: "When this creature enters, untap [param lands]", up to two lands
## unless given.
func _cloud(lands: ChosenSelection = null) -> MmCardDefinition:
	var untap: UntapEffect = UntapEffect.new()
	untap.selection = _up_to_two_lands() if lands == null else lands
	var effects: Array[MmEffect] = [untap]
	var cloud: MmCardDefinition = Scenario.creature("Cloud", 1, 1,
		[Scenario.triggered(Scenario.enters(IsSourceFilter.new()), effects)])
	cloud.mana_cost = Scenario.mana_cost(2)
	return cloud


## Casts the Cloud and plays on to its trigger's choice, or past it when nothing is asked.
## Returns the lands tapped to pay for it, in ID order.
func _cast_cloud(engine: MmEngine) -> Array[int]:
	var untapped: Array[int] = _untapped_lands(engine)
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Cloud")), "")
	assert_eq(Scenario.autoplay(engine, func(running: MmEngine) -> bool:
		return running.pending_decision() is ChoosePermanentsDecision \
			or (running.game_state().stack.objects().is_empty() and Scenario.permanent_named(running, running.hero().id, "Cloud") != -1)), "")
	var tapped: Array[int] = []
	for land: int in untapped:
		if engine.game_state().object(land).is_tapped:
			tapped.append(land)
	return tapped


func _untapped_lands(engine: MmEngine) -> Array[int]:
	var found: Array[int] = []
	for permanent: MmGameObject in engine.game_state().battlefield.objects():
		if permanent.controller_id == engine.hero().id and not permanent.is_tapped \
				and engine.game_state().characteristics_of(permanent).has_card_type(MmCardTypes.CardType.LAND):
			found.append(permanent.id)
	return found


## The Hero in their main phase of Game Turn 3, with two Forests played and [param cloud]
## in hand, against a Villain with a Plains.
func _hero_main(cloud: MmCardDefinition = null) -> MmEngine:
	var hero_cards: Array[MmCardDefinition] = Scenario.deck_of(Scenario.basic_land("Forest"), 16,
		_cloud() if cloud == null else cloud, 24)
	var villain_cards: Array[MmCardDefinition] = Scenario.deck_of(Scenario.basic_land("Plains"), 16, Scenario.vanilla("Card"), 24)
	var setup: MmEncounterSetup = Scenario.setup_with(hero_cards, villain_cards)
	var engine: MmEngine = Scenario.find_engine(setup, func(running: MmEngine) -> bool:
		return Scenario.ready_in_main(running, 3, 2, "Cloud"))
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
