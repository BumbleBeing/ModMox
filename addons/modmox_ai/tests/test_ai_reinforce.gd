extends GutTest
## The Agent reinforces (engine ADR 0114): putting counters on a creature has no Timing Tag,
## so it is weighed at any priority by its one-step simulation, and in a fight it pays.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")
const Step := MmTurn.Step


func test_a_blocked_creature_is_reinforced_to_win_its_fight() -> void:
	# The 2/2 Bears blocked by a 3/3 Giant: two counters make it a 4/4 that kills it and lives.
	var engine: MmEngine = AiScenario.ready_with([Scenario.creature("Bears", 2, 2)], [Scenario.creature("Giant", 3, 3)],
		[Scenario.reinforcer("Reinforcer", 2)], [], Step.DECLARE_ATTACKERS)
	assert_not_null(engine)
	var bears: int = Scenario.permanent_named(engine, engine.hero().id, "Bears")
	var giant: int = Scenario.permanent_named(engine, engine.villain().id, "Giant")
	engine.submit([bears])
	Scenario.pass_to_blockers(engine)
	engine.submit([[giant, bears]])
	AiScenario.pass_to(engine, engine.hero().id, PriorityDecision)
	var agent: AiAgent = AiAgent.new()

	var play: int = AiScenario.ask(engine, agent)

	var activation: ActivateAbilityAction = AiScenario.action_at(engine, play) as ActivateAbilityAction
	assert_not_null(activation, "It reinforces.")
	if activation == null:
		return
	assert_eq(engine.game_state().characteristics_of(engine.game_state().object(activation.object_id)).name, "Reinforcer")
	assert_eq(engine.submit(play), "")
	assert_eq(AiScenario.chosen_target(engine, AiScenario.ask(engine, agent)).id, bears)
