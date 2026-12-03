extends GutTest
## Arc Trail's "2 damage to any target and 1 damage to any other target" (engine ADR 0014's
## fifth addendum): the Agent is offered only targets it has not chosen yet, and each target
## is aimed by the damage dealt to it, so the 2 kills a 2/2 and the 1 the Squire, not the
## other 2/2, which 1 damage would not kill.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")


func test_full_and_cheap_aim_the_one_damage_at_the_one_toughness_creature() -> void:
	for mode: AiAgent.Mode in [AiAgent.Mode.FULL, AiAgent.Mode.CHEAP]:
		var engine: MmEngine = Scenario.hero_main([], [_arc_trail()],
			[Scenario.creature("Wolf", 2, 2), Scenario.creature("Bear", 2, 2), Scenario.creature("Squire", 1, 1)])
		assert_not_null(engine, "No seed gave the needed board.")
		var agent: AiAgent = AiAgent.new(null, mode)
		assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Arc Trail")), "")
		while engine.pending_decision() is ChooseTargetDecision:
			assert_eq(AiScenario.let_answer(engine, agent), "")
		assert_eq(Scenario.auto_pay(engine), "")
		assert_eq(Scenario.resolve_stack(engine), "")

		var two_twos_killed: int = [Scenario.permanent_named(engine, engine.villain().id, "Wolf"),
			Scenario.permanent_named(engine, engine.villain().id, "Bear")].count(-1)
		assert_eq(two_twos_killed, 1, "Mode %d: 2 damage killed one 2/2." % mode)
		assert_eq(Scenario.permanent_named(engine, engine.villain().id, "Squire"), -1, "Mode %d: 1 damage killed it." % mode)


## "Arc Trail deals 2 damage to any target and 1 damage to any other target."
func _arc_trail() -> MmCardDefinition:
	var other: TargetRequirement = Scenario.any_target()
	other.is_other = true
	return Scenario.sorcery("Arc Trail", Scenario.mana_cost(0), [Scenario.any_target(), other],
		[Scenario.deal_damage(2, Scenario.targeted(0)), Scenario.deal_damage(1, Scenario.targeted(1))])
