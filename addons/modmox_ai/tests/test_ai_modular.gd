extends GutTest
## The Agent and modular (CR 702.43a): "When this permanent is put into a graveyard from the
## battlefield, you may put a +1/+1 counter on target artifact creature for each +1/+1 counter
## on this permanent." Putting +1/+1 counters helps what it reaches, so the Agent aims them at
## its own artifact creature, and when only the Hero's can be targeted it must choose one but
## says no to the "you may". Arcbound is a 0/0 artifact creature costing {0} with modular 1;
## Golem and Bot are 2/2 artifact creatures costing {0}.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")


func test_it_puts_the_counters_on_its_own_artifact_creature_rather_than_the_heros() -> void:
	var engine: MmEngine = _arcbound_dies([Scenario.arcbound(), Scenario.golem()])
	var own: MmReference = MmReference.to_object(Scenario.permanent_named(engine, engine.villain().id, "Golem"))

	for agent: AiAgent in _agents():
		assert_true(AiScenario.chosen_target(engine, AiScenario.ask(engine, agent)).equals(own), agent.explain_detail())
	assert_eq(AiScenario.let_answer(engine, AiAgent.new(null, AiAgent.Mode.CHEAP)), "")
	assert_eq(AiScenario.pass_to(engine, engine.villain().id, ChooseYesOrNoDecision), "")
	for agent: AiAgent in _agents():
		assert_eq(AiScenario.ask(engine, agent), ChooseYesOrNoDecision.Choice.YES, agent.explain_detail())


func test_with_only_the_heros_artifact_creature_to_target_it_says_no() -> void:
	var engine: MmEngine = _arcbound_dies([Scenario.arcbound()])
	assert_eq(engine.submit(0), "", "The Hero's Bot is the only target, and one must be chosen.")

	assert_eq(AiScenario.pass_to(engine, engine.villain().id, ChooseYesOrNoDecision), "")

	for agent: AiAgent in _agents():
		assert_eq(AiScenario.ask(engine, agent), ChooseYesOrNoDecision.Choice.NO, agent.explain_detail())


## A CHEAP Agent, and a FULL one that simulates each answer.
func _agents() -> Array[AiAgent]:
	return [AiAgent.new(null, AiAgent.Mode.CHEAP), AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy())]


## The Hero's main phase on Game Turn 3, the Hero's Bot against [param villain_permanents],
## having Shocked the Villain's Arcbound, whose trigger asks the Villain for its target.
func _arcbound_dies(villain_permanents: Array[MmCardDefinition]) -> MmEngine:
	var engine: MmEngine = AiScenario.ready_with([Scenario.golem("Bot")], villain_permanents,
		[Scenario.free_shock("Shock", 1)])
	assert_not_null(engine, "No seed gave the needed hand.")
	var arcbound: int = Scenario.permanent_named(engine, engine.villain().id, "Arcbound")
	assert_eq(Scenario.cast_and_resolve(engine, "Shock", [MmReference.to_object(arcbound)]), "")
	var asked: ChooseTargetDecision = engine.pending_decision() as ChooseTargetDecision
	assert_true(asked != null and asked.player_id == engine.villain().id, "Its trigger asks the Villain for a target.")
	return engine
