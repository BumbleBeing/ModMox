extends GutTest
## The Agent and "This creature attacks each combat if able." (CR 508.1d): a creature that must
## attack is in every declaration the Agent makes, even where it would hold the creature back,
## and the engine accepts that declaration.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")


func test_a_creature_that_must_attack_attacks_into_a_blocker_that_kills_it() -> void:
	# A Bear alone holds back from a Hill Giant (test_ai_combat); this one may not.
	for agent: AiAgent in [AiAgent.new(null, AiAgent.Mode.CHEAP), AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy()),
			AiAgent.new()]:
		var wolf_card: MmCardDefinition = Scenario.creature("Wolf", 2, 2, [AttacksEachCombatAbility.new()])
		var engine: MmEngine = Scenario.combat_ready([wolf_card], [AiScenario.free_alpha("hill_giant")])
		assert_not_null(engine, "No seed gave the needed hands.")
		var wolf: int = Scenario.permanent_named(engine, engine.hero().id, "Wolf")

		var attackers: Array = AiScenario.ask(engine, agent)

		assert_eq(attackers, [wolf])
		assert_eq(engine.submit(attackers), "")


func test_the_others_still_hold_back_beside_it() -> void:
	for agent: AiAgent in [AiAgent.new(null, AiAgent.Mode.CHEAP), AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy()),
			AiAgent.new()]:
		var wolf_card: MmCardDefinition = Scenario.creature("Wolf", 2, 2, [AttacksEachCombatAbility.new()])
		var engine: MmEngine = Scenario.combat_ready([wolf_card, AiScenario.free_alpha("grizzly_bears")],
			[AiScenario.free_alpha("hill_giant"), AiScenario.free_alpha("hill_giant")])
		assert_not_null(engine, "No seed gave the needed hands.")
		var wolf: int = Scenario.permanent_named(engine, engine.hero().id, "Wolf")

		var attackers: Array = AiScenario.ask(engine, agent)

		assert_eq(attackers, [wolf], "The Bears would die to either Giant.")
