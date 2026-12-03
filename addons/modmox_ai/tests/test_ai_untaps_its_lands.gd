extends GutTest
## "Untap up to two lands", as Cloud of Faeries says (engine ADR 0014's sixth addendum): an
## Agent, FULL or CHEAP, untaps its own tapped lands, as many as it may, and never the other
## player's. Cloud is a 1/1 costing {2}: "When this creature enters, untap up to two lands."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")


func test_a_full_agent_untaps_the_two_lands_it_tapped() -> void:
	_assert_untaps_its_own(AiAgent.new())


func test_a_cheap_agent_untaps_the_two_lands_it_tapped() -> void:
	_assert_untaps_its_own(AiAgent.new(null, AiAgent.Mode.CHEAP))


func _assert_untaps_its_own(agent: AiAgent) -> void:
	var engine: MmEngine = _hero_main()
	var forests: Array[int] = Scenario.permanents_named(engine, engine.hero().id, "Forest")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Cloud")), "")
	assert_eq(Scenario.autoplay(engine, func(running: MmEngine) -> bool:
		return running.pending_decision() is ChoosePermanentsDecision), "")

	var picked: Array = AiScenario.ask(engine, agent)

	picked.sort()
	assert_eq(picked, forests, "Its own two tapped Forests, not the Villain's Plains.")
	assert_eq(engine.submit(picked), "")


## A 1/1 costing {2}: "When this creature enters, untap up to two lands."
func _cloud() -> MmCardDefinition:
	var lands: ChosenSelection = ChosenSelection.new()
	lands.filter = Scenario.of_type(MmCardTypes.CardType.LAND)
	lands.most = 2
	var untap: UntapEffect = UntapEffect.new()
	untap.selection = lands
	var effects: Array[MmEffect] = [untap]
	var cloud: MmCardDefinition = Scenario.creature("Cloud", 1, 1,
		[Scenario.triggered(Scenario.enters(IsSourceFilter.new()), effects)])
	cloud.mana_cost = Scenario.mana_cost(2)
	return cloud


## The Hero in their main phase of Game Turn 3, with two Forests played and the Cloud in
## hand, against a Villain with a Plains.
func _hero_main() -> MmEngine:
	var hero_cards: Array[MmCardDefinition] = Scenario.deck_of(Scenario.basic_land("Forest"), 16, _cloud(), 24)
	var villain_cards: Array[MmCardDefinition] = Scenario.deck_of(Scenario.basic_land("Plains"), 16, Scenario.vanilla("Card"), 24)
	var engine: MmEngine = Scenario.find_engine(Scenario.setup_with(hero_cards, villain_cards), func(running: MmEngine) -> bool:
		return Scenario.ready_in_main(running, 3, 2, "Cloud") \
			and Scenario.permanents_named(running, running.villain().id, "Plains").size() == 1)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
