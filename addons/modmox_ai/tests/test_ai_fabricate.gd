extends GutTest
## The Agent and fabricate (CR 702.123a): "you may put N +1/+1 counters on it. If you don't,
## create N 1/1 colorless Servo artifact creature tokens." Its yes or no is a plain "you may",
## which a CHEAP Agent answers yes, as it does any that helps it, and a FULL Agent answers by
## simulating both. Fabricator is a 1/1 costing {0} with fabricate 2, and Anthem an enchantment
## costing {0} with "Creatures you control get +1/+1."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")


func test_a_cheap_agent_puts_the_counters_on_it() -> void:
	var engine: MmEngine = _fabricator_asked([])
	var agent: AiAgent = AiAgent.new(null, AiAgent.Mode.CHEAP)

	assert_eq(AiScenario.ask(engine, agent), ChooseYesOrNoDecision.Choice.YES)


func test_with_an_anthem_a_full_agent_takes_the_servos() -> void:
	# The Anthem makes each Servo a 2/2: three 2/2s, against one 4/4.
	var engine: MmEngine = _fabricator_asked([_anthem()])
	var agent: AiAgent = AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy())

	var answer: int = AiScenario.ask(engine, agent)

	assert_eq(agent.explain(), AiAgent.Reason.BEST_SCORE)
	assert_eq(answer, ChooseYesOrNoDecision.Choice.NO, "Both answers were simulated: %s" % agent.explain_detail())


## The Hero's main phase on Game Turn 3 with [param hero_permanents] in play, having cast a
## Fabricator, asked whether to put its counters on it.
func _fabricator_asked(hero_permanents: Array[MmCardDefinition]) -> MmEngine:
	var engine: MmEngine = AiScenario.ready_with(hero_permanents, [], [Scenario.fabricator()])
	assert_not_null(engine, "No seed gave the needed hand.")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Fabricator")), "")
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")
	return engine


func _anthem() -> MmCardDefinition:
	var anthem: MmCardDefinition = Scenario.vanilla("Anthem")
	anthem.card_types = [MmCardTypes.CardType.ENCHANTMENT]
	anthem.mana_cost = Scenario.mana_cost(0)
	anthem.abilities = [Scenario.continuous_static([Scenario.modify_pt(1, 1,
		Scenario.each_creature(ControlledByFilter.new()))] as Array[MmContinuousEffect])]
	return anthem
