extends GutTest
## The Agent and storm's "You may choose new targets for the copies" (CR 707.10c, engine ADR
## 0083's addendum): asked whether a copy keeps its target, it answers as it chooses any
## target. The Hero casts Gift, then Storm Shock (1 damage to any target, with storm) at the
## Villain, who has a 1/1 Wolf: the copy is turned on the Wolf, which it kills.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")


func test_it_turns_a_copy_on_a_creature_it_kills() -> void:
	for agent: AiAgent in [AiAgent.new(null, AiAgent.Mode.CHEAP), AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy()),
			AiAgent.new()]:
		var gift: MmCardDefinition = Scenario.instant("Gift", Scenario.mana_cost(0), [], [Scenario.gain_life(1, Scenario.you())])
		var engine: MmEngine = AiScenario.ready_with([], [Scenario.creature("Wolf", 1, 1)],
			[gift, Scenario.storm_shock("Storm Shock", 1)])
		assert_not_null(engine)
		assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")
		assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Storm Shock"),
			[MmReference.to_player(engine.villain().id)]), "")
		assert_eq(Scenario.pass_priority(engine), "")
		assert_eq(Scenario.pass_priority(engine), "")
		assert_true(engine.pending_decision() is ChooseNewTargetDecision)

		var target: MmReference = AiScenario.chosen_target(engine, AiScenario.ask(engine, agent))

		assert_eq(target.id, Scenario.permanent_named(engine, engine.villain().id, "Wolf"), "A creature dies, not 1 life.")
