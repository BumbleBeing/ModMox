extends GutTest
## The Agent and "Move a +1/+1 counter from this artifact onto target creature" (CR 122.5,
## engine ADR 0096's third addendum), Explorer's Cache's tap ability. The effect gives no
## Timing Tag, so the ability is considered in its controller's main phase, and the counters on
## the artifact are worth nothing to the Board Evaluator: a FULL Agent moves one in its main
## phase, once it has cast what its hand holds, and both Agents aim it at their own creature,
## never the other player's. Cache is an artifact costing {0} with Explorer's Cache's first
## and last abilities, entering with two +1/+1 counters; Squire a 1/1 and Ogre a 4/4, each
## costing {0}.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")


func test_it_moves_a_counter_in_its_main_phase_onto_its_own_creature() -> void:
	var engine: MmEngine = AiScenario.ready_with([Scenario.cache(), Scenario.creature("Squire", 1, 1)],
		[Scenario.creature("Ogre", 4, 4)])
	assert_not_null(engine, "No seed gave the needed board.")
	var cache: int = Scenario.permanent_named(engine, engine.hero().id, "Cache")
	var agent: AiAgent = AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy())

	# Its hand holds free copies of its permanents, which it casts first.
	var activated: bool = false
	for attempt: int in 10:
		var play: int = AiScenario.ask(engine, agent)
		var activation: ActivateAbilityAction = AiScenario.action_at(engine, play) as ActivateAbilityAction
		assert_eq(engine.submit(play), "")
		if activation != null and activation.object_id == cache:
			activated = true
			break
		assert_eq(Scenario.resolve_stack(engine), "")

	assert_true(activated, "It moves a counter in its main phase.")
	assert_true(engine.pending_decision() is ChooseTargetDecision)
	if engine.pending_decision() is ChooseTargetDecision:
		for asked: AiAgent in [agent, AiAgent.new(null, AiAgent.Mode.CHEAP)]:
			var chosen: MmReference = AiScenario.chosen_target(engine, AiScenario.ask(engine, asked))
			assert_eq(engine.game_state().object(chosen.id).controller_id, engine.hero().id, asked.explain_detail())
