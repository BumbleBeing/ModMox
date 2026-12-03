extends GutTest
## "Choose odd or even" as a spell resolves (CR 608.2d, engine ADR 0119): a
## ChooseOddOrEvenEffect asks its controller a ChooseOddOrEvenDecision as it begins, and the
## answer is kept for the effects after it, as Extinction Event's "Exile each creature with
## mana value of the chosen quality" reads it through a ManaValueFilter with
## [member ManaValueFilter.is_of_chosen_parity]. Zero is even (CR 202.3, the card's reminder).
## Extinction is a sorcery costing {0} with those two sentences. The Hero fetches One, Two and
## Three, creatures of those mana values, onto the battlefield; the Villain's Zero costs {0}.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const ODD := ChooseOddOrEvenDecision.Choice.ODD
const EVEN := ChooseOddOrEvenDecision.Choice.EVEN


func test_odd_or_even_is_asked_of_the_caster_as_the_spell_resolves() -> void:
	var engine: MmEngine = _hero_main()

	assert_eq(_cast_to_parity(engine), "")

	var asked: ChooseOddOrEvenDecision = engine.pending_decision() as ChooseOddOrEvenDecision
	assert_not_null(asked, "CR 608.2d: chosen as the spell resolves.")
	assert_eq(asked.player_id, engine.hero().id)
	assert_eq(asked.stack_object_id, Scenario.stack_ids(engine)[0])


func test_odd_exiles_each_creature_of_odd_mana_value() -> void:
	var engine: MmEngine = _hero_main()
	assert_eq(_cast_to_parity(engine), "")

	assert_eq(engine.submit(ODD), "")

	assert_eq(_creatures(engine), ["Two", "Zero"])
	assert_eq(_exiled(engine), ["One", "Three"])


func test_even_exiles_each_creature_of_even_mana_value_and_zero_is_even() -> void:
	var engine: MmEngine = _hero_main()
	assert_eq(_cast_to_parity(engine), "")

	assert_eq(engine.submit(EVEN), "")

	assert_eq(_creatures(engine), ["One", "Three"])
	assert_eq(_exiled(engine), ["Two", "Zero"], "Zero is even.")


func test_the_decision_says_what_each_answer_would_reach() -> void:
	# So a player can see which creatures each answer would exile.
	var engine: MmEngine = _hero_main()
	assert_eq(_cast_to_parity(engine), "")

	var asked: ChooseOddOrEvenDecision = engine.pending_decision() as ChooseOddOrEvenDecision

	assert_eq(_names_of(engine, asked.reached[ODD]), ["One", "Three"])
	assert_eq(_names_of(engine, asked.reached[EVEN]), ["Two", "Zero"])


func test_a_filter_of_the_chosen_parity_matches_nothing_before_a_choice() -> void:
	var engine: MmEngine = _hero_main()
	var filter: ManaValueFilter = ManaValueFilter.new()
	filter.is_of_chosen_parity = true
	var unchosen: MmEffectContext = MmEffectContext.new(engine.hero().id, 0)
	var zero: MmReference = MmReference.to_object(Scenario.permanent_named(engine, engine.villain().id, "Zero"))

	assert_false(filter.matches(engine.game_state(), zero, unchosen))
	assert_true(filter.matches(engine.game_state(), zero, unchosen.with_chosen_parity(EVEN)))
	assert_false(filter.matches(engine.game_state(), zero, unchosen.with_chosen_parity(ODD)))


func test_an_answer_that_is_neither_is_refused() -> void:
	var engine: MmEngine = _hero_main()
	assert_eq(_cast_to_parity(engine), "")

	assert_ne(engine.submit(2), "")
	assert_true(engine.pending_decision() is ChooseOddOrEvenDecision, "Still asked.")


# --- Helpers ---------------------------------------------------------------------------


func _extinction() -> MmCardDefinition:
	var parity: ManaValueFilter = ManaValueFilter.new()
	parity.is_of_chosen_parity = true
	return Scenario.sorcery("Extinction", Scenario.mana_cost(0), [],
		[ChooseOddOrEvenEffect.new(), Scenario.exile(Scenario.each_creature(parity))])


func _fetch() -> MmCardDefinition:
	return Scenario.free_seek("Creature Fetch",
		Scenario.search(Scenario.of_type(MmCardTypes.CardType.CREATURE), 3, MmZone.Kind.BATTLEFIELD))


## Casts Extinction and passes until odd or even is asked.
func _cast_to_parity(engine: MmEngine) -> String:
	var error: String = Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Extinction"))
	if error != "":
		return error
	return Scenario.autoplay(engine, func(running: MmEngine) -> bool: return running.pending_decision() is ChooseOddOrEvenDecision)


## The names of the creatures on the battlefield, in order.
func _creatures(engine: MmEngine) -> Array[String]:
	var found: Array[String] = []
	for permanent: MmGameObject in engine.game_state().battlefield.objects():
		var characteristics: MmCharacteristics = engine.game_state().characteristics_of(permanent)
		if characteristics.card_types.has(MmCardTypes.CardType.CREATURE):
			found.append(characteristics.name)
	found.sort()
	return found


## The names of the cards in exile, in alphabetical order.
func _exiled(engine: MmEngine) -> Array[String]:
	var found: Array[String] = Scenario.names(engine, engine.game_state().exile)
	found.sort()
	return found


## The names of the objects [param ids], in alphabetical order.
func _names_of(engine: MmEngine, ids: Array) -> Array[String]:
	var found: Array[String] = []
	for id: int in ids:
		found.append(engine.game_state().characteristics_of(engine.game_state().object(id)).name)
	found.sort()
	return found


func _hero_main() -> MmEngine:
	var one: MmCardDefinition = Scenario.creature("One", 1, 1, [], Scenario.mana_cost(1))
	var two: MmCardDefinition = Scenario.creature("Two", 2, 2, [], Scenario.mana_cost(2))
	var three: MmCardDefinition = Scenario.creature("Three", 3, 3, [], Scenario.mana_cost(3))
	var zero: MmCardDefinition = Scenario.creature("Zero", 1, 1)
	var hand: Array[MmCardDefinition] = [_fetch(), _extinction()]
	var no_cards: Array[MmCardDefinition] = []
	var deck: Array[MmCardDefinition] = [_fetch(), _extinction(), one, two, three]
	var setup: MmEncounterSetup = Scenario.combat_setup(no_cards, [zero], deck)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, no_cards, [zero], hand, no_cards, 3,
		MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	if engine != null:
		assert_eq(Scenario.fetch_lands(engine, ["One", "Two", "Three"], "Creature Fetch"), "")
	return engine
