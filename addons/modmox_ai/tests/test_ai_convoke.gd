extends GutTest
## The Agent casts a spell with convoke (engine ADR 0113): the engine offers its cast once
## its creatures can help pay, so the Agent needs no rule of its own to choose it, and the
## payment planner taps a creature for convoke as it would tap a creature for mana.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")
const G: MmMana.Type = MmMana.Type.GREEN
const GREEN: MmCardTypes.CardColor = MmCardTypes.CardColor.GREEN


func test_a_creature_with_convoke_is_cast_with_a_green_creature_helping_pay() -> void:
	# Two Druids make {G}{G}; the Herd costs {2}{G}, so the Cub's convoke pays the rest.
	var herd: MmCardDefinition = Scenario.creature("Herd", 3, 3, [ConvokeAbility.new()], Scenario.mana_cost(2, [G]))
	var druid: MmCardDefinition = Scenario.colored_creature("Druid", [GREEN], 0, 1, [Scenario.tap_for_mana(G, 1)])
	var engine: MmEngine = AiScenario.ready_with([druid, druid.duplicate(true), Scenario.colored_creature("Cub", [GREEN])], [], [herd])
	assert_not_null(engine)
	var agent: AiAgent = AiAgent.new()

	var casts_herd: bool = false
	for answered: int in 6:
		if not engine.pending_decision() is PriorityDecision or engine.pending_decision().player_id != engine.hero().id:
			break
		var play: int = AiScenario.ask(engine, agent)
		casts_herd = AiScenario.cast_name(engine, play) == "Herd"
		assert_eq(engine.submit(play), "")
		if casts_herd:
			break
		Scenario.resolve_stack(engine)
	assert_true(casts_herd, "Two Druids alone make only two of its three mana.")
	if not casts_herd:
		return
	var convoked: bool = false
	while engine.pending_decision() is PayManaDecision:
		var answer: int = AiScenario.ask(engine, agent)
		convoked = convoked or (engine.pending_decision() as PayManaDecision).actions[answer] is ConvokeAction
		assert_eq(engine.submit(answer), "")
	assert_true(convoked, "A creature tapped for convoke paid part of it.")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_ne(Scenario.permanent_named(engine, engine.hero().id, "Herd"), -1)
