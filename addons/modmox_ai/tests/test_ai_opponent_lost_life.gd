extends GutTest
## A creature whose "enters" ability works only if an opponent lost life this turn, as Bat
## Whisperer's does (engine ADR 0082's second addendum), is held for its controller's
## postcombat main phase (Timing Tag AFTER_ATTACKING), when an attack has had its chance to
## make them lose it. Whisperer is a 4/2 costing {0}: "When this creature enters, if an
## opponent lost life this turn, you gain 1 life."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")
const Step := MmTurn.Step
const Tag := AiTiming.Tag


func test_casting_it_is_tagged_after_attacking() -> void:
	var engine: MmEngine = AiScenario.ready_with([], [], [Scenario.whisperer()])
	assert_not_null(engine)
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision

	var index: int = Scenario.cast_index(decision, Scenario.card_in_hand(engine, engine.hero(), "Whisperer"))

	assert_ne(index, -1)
	if index != -1:
		assert_eq(AiTiming.tag_of_action(engine.game_state(), decision.actions[index]), Tag.AFTER_ATTACKING)


func test_your_own_life_lost_is_not_a_reason_to_wait() -> void:
	var own: MmCardDefinition = Scenario.creature("Mourner", 4, 2, [Scenario.triggered(Scenario.enters(IsSourceFilter.new()),
		[Scenario.gain_life(1, Scenario.you())], [], Scenario.lost_life_this_turn(MmTrigger.Whose.YOU))])
	var engine: MmEngine = AiScenario.ready_with([], [], [own])
	assert_not_null(engine)
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision

	var index: int = Scenario.cast_index(decision, Scenario.card_in_hand(engine, engine.hero(), "Mourner"))

	assert_ne(index, -1)
	if index != -1:
		assert_ne(AiTiming.tag_of_action(engine.game_state(), decision.actions[index]), Tag.AFTER_ATTACKING)
