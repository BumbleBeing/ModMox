extends GutTest
## The Agent and Pack Guardian's "When this creature enters, you may discard a land card. If
## you do, create a 2/2 green Wolf creature token.": the discard is a cost said yes to, which a
## CHEAP Agent pays and a FULL Agent weighs by simulation, as Irreverent Gremlin's is, and only
## the land cards are offered to discard. Guardian is a 4/3 costing {0} with that ability, and
## Rock an instant costing {7}.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")


func test_a_cheap_agent_discards_a_land_card_for_the_wolf() -> void:
	var engine: MmEngine = _guardian_ready()
	var agent: AiAgent = AiAgent.new(null, AiAgent.Mode.CHEAP)
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Guardian")), "")
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")

	var answer: int = AiScenario.ask(engine, agent)

	assert_eq(answer, ChooseYesOrNoDecision.Choice.YES)
	assert_eq(engine.submit(answer), "")
	var discard: ChooseCardsToDiscardDecision = engine.pending_decision() as ChooseCardsToDiscardDecision
	assert_not_null(discard, "Two land cards to choose between.")
	var discarded: Array = AiScenario.ask(engine, agent) as Array
	var card: MmGameObject = engine.game_state().object(discarded[0] as int)
	assert_true(engine.game_state().characteristics_of(card).card_types.has(MmCardTypes.CardType.LAND))
	assert_eq(engine.submit(discarded), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.tokens_on_battlefield(engine).size(), 1, "The Wolf.")


func test_a_full_agent_answers_the_discard_by_simulation() -> void:
	var engine: MmEngine = _guardian_ready()
	var agent: AiAgent = AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy())
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Guardian")), "")
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")

	AiScenario.ask(engine, agent)

	assert_eq(agent.explain(), AiAgent.Reason.BEST_SCORE)
	assert_true(agent.explain_detail().contains(":"), "Both answers were simulated: %s" % agent.explain_detail())


## The Hero's main phase on Game Turn 3 with a Guardian, a Rock, a Forest and a Mountain in hand.
func _guardian_ready() -> MmEngine:
	var wolf: MmCardDefinition = Scenario.token(2, 2, [MmCardTypes.CardColor.GREEN], ["Wolf"])
	var guardian: MmCardDefinition = Scenario.creature("Guardian", 4, 3, [Scenario.triggered(
		Scenario.enters(IsSourceFilter.new()), [Scenario.may_pay(Scenario.discard_cards_cost(1,
			Scenario.of_type(MmCardTypes.CardType.LAND)), Scenario.create_tokens(wolf))])])
	var rock: MmCardDefinition = Scenario.instant("Rock", Scenario.mana_cost(7), [], [Scenario.gain_life(1, Scenario.you())])
	var engine: MmEngine = AiScenario.ready_with([], [], [guardian, rock, Scenario.basic_land("Forest"),
		Scenario.basic_land("Mountain")])
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine
