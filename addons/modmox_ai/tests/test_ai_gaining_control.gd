extends GutTest
## The Agent and Mind Flayer's "When this creature enters, gain control of target creature for
## as long as you control this creature." (ADR 0109): gaining control is aimed like removal,
## at the other player's creature worth most, never at the Agent's own.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")


func test_the_trigger_takes_the_opposing_creature_worth_most() -> void:
	for agent: AiAgent in [AiAgent.new(null, AiAgent.Mode.CHEAP), AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy()),
			AiAgent.new()]:
		var engine: MmEngine = AiScenario.ready_with([], [Scenario.creature("Ogre", 4, 4), Scenario.creature("Squire", 1, 1)],
			[Scenario.flayer()])
		assert_not_null(engine, "No seed gave the needed hand.")
		var ogre: int = Scenario.permanent_named(engine, engine.villain().id, "Ogre")
		assert_eq(Scenario.cast_and_resolve(engine, "Flayer"), "")
		assert_true(engine.pending_decision() is ChooseTargetDecision, "The trigger's target.")

		var aimed: int = AiScenario.ask(engine, agent)

		assert_eq(AiScenario.chosen_target(engine, aimed).id, ogre)
		assert_eq(engine.submit(aimed), "")
		assert_eq(Scenario.resolve_stack(engine), "")
		assert_eq(engine.game_state().object(ogre).controller_id, engine.hero().id)


func test_gaining_control_is_removal() -> void:
	var effects: Array[MmEffect] = [Scenario.gain_control(Scenario.targeted(0))]

	assert_eq(AiTiming.tag_of_effects(effects), AiTiming.Tag.REMOVAL)
	assert_true(AiTiming.is_harmful(effects), "It is aimed at the other player's creatures.")
