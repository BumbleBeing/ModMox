extends GutTest
## "Discard your hand" as a cost (engine ADR 0088's sixth addendum) needs nothing of the
## Agent's own: the simulation sees the hand gone, so an empty hand pays it for free and a
## hand of good cards is too dear. An ability that only draws has the Timing Tag SPARE_MANA,
## so it is weighed at the other player's end step. Rummage is an enchantment costing {0}
## with Reverberating Summons's second ability at {1}: "{1}, Discard your hand, Sacrifice
## this enchantment: Draw two cards.", and the Mana Bird pays its {1}.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")
const Step := MmTurn.Step


func test_with_an_empty_hand_it_trades_the_rummage_for_two_cards() -> void:
	var purge: MmCardDefinition = Scenario.sorcery("Purge", Scenario.mana_cost(0), [], [Scenario.discard(7, Scenario.you())])
	var engine: MmEngine = _ready_holding(purge)
	assert_eq(Scenario.cast_and_resolve(engine, "Purge"), "")
	assert_eq(engine.hero().hand.size(), 0, "The Purge emptied the hand.")
	_pass_to_the_villains_end_step(engine)

	var answer: int = AiScenario.ask(engine, AiAgent.new())

	var action: ActivateAbilityAction = AiScenario.action_at(engine, answer) as ActivateAbilityAction
	assert_not_null(action, "Two cards for an enchantment that does nothing else.")
	if action != null:
		assert_eq(action.object_id, Scenario.permanent_named(engine, engine.hero().id, "Rummage"))


func test_with_a_hand_of_good_cards_it_keeps_them() -> void:
	# Craw Wurms cost six, so they wait in the hand.
	var engine: MmEngine = _ready_holding(AiScenario.alpha("craw_wurm"))
	_pass_to_the_villains_end_step(engine)
	assert_gt(engine.hero().hand.size(), 2, "More cards than the two it would draw.")

	var agent: AiAgent = AiAgent.new()

	var answer: int = AiScenario.ask(engine, agent)

	assert_true(AiScenario.action_at(engine, answer) is PassAction, "Its hand is worth more than two cards.")
	assert_ne(agent.explain(), AiAgent.Reason.NOTHING_WORTH_DOING, "It weighed the draw, in its window.")


## Answers with the default test answers until the Hero has priority in the Villain's end
## step of Game Turn 4.
func _pass_to_the_villains_end_step(engine: MmEngine) -> void:
	assert_eq(Scenario.play_until_step(engine, 4, Step.END), "")
	assert_eq(AiScenario.pass_to(engine, engine.hero().id, PriorityDecision), "")
	assert_eq(engine.game_state().step, Step.END)


## The Hero in their main phase of Game Turn 3 with a Rummage and a Mana Bird cast on Game
## Turn 1, holding [param held].
func _ready_holding(held: MmCardDefinition) -> MmEngine:
	var engine: MmEngine = AiScenario.ready_with([Scenario.rummage(), Scenario.mana_bird()], [], [held])
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine
