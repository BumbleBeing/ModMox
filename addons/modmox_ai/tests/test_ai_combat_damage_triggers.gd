extends GutTest
## The Agent and "Whenever this creature deals combat damage to a player"
## (DealsCombatDamageTrigger), as Briar Hydra's: an attacker that would trigger it attacks on
## its own merits, and the trigger's target is chosen as any triggered ability's is. Hydra is
## a 6/6 costing {0} with trample and "Whenever this creature deals combat damage to a player,
## put two +1/+1 counters on target creature you control."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")


func test_a_cheap_agent_attacks_an_open_board_and_puts_the_counters_on_its_most_valuable_creature() -> void:
	var engine: MmEngine = AiScenario.ready_with([_hydra(), Scenario.creature("Bear", 2, 2)], [], [], [],
		MmTurn.Step.DECLARE_ATTACKERS)
	assert_not_null(engine, "No seed gave the needed hand.")
	var agent: AiAgent = AiAgent.new(null, AiAgent.Mode.CHEAP)
	var hydra: int = Scenario.permanent_named(engine, engine.hero().id, "Hydra")

	var attackers: Array = AiScenario.ask(engine, agent) as Array
	assert_true(attackers.has(hydra), "Nothing can block it.")
	assert_eq(engine.submit(attackers), "")
	assert_eq(AiScenario.pass_to(engine, engine.hero().id, ChooseTargetDecision), "")
	var target: int = AiScenario.ask(engine, agent) as int

	assert_true(AiScenario.chosen_target(engine, target).equals(MmReference.to_object(hydra)),
		"The Hydra is worth more than the Bear.")
	assert_eq(engine.submit(target), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.counters_on(engine, hydra, MmCounter.Kind.PLUS_ONE_PLUS_ONE), 2)


## A 6/6 costing {0} with trample and Briar Hydra's trigger, putting two counters.
func _hydra() -> MmCardDefinition:
	var counters: TriggeredAbility = Scenario.triggered(Scenario.deals_combat_damage(),
		[Scenario.put_counters(MmCounter.Kind.PLUS_ONE_PLUS_ONE, 2, Scenario.targeted(0))],
		[Scenario.target(Scenario.creature_you_control())])
	return Scenario.creature("Hydra", 6, 6, [TrampleAbility.new(), counters])
