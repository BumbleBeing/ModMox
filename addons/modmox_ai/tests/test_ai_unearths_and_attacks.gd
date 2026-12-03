extends GutTest
## Unearth (CR 702.84a, engine ADR 0094's second addendum): the creature returns with haste
## and is exiled at the next end step, so it is worth its mana only while it can still
## attack. Unearth is tagged BEFORE_ATTACKING, considered only in its controller's precombat
## main phase, and a FULL Agent unearths its creature and attacks with it into an empty
## board. (A CHEAP Agent never activates abilities.) Mutt is a 2/1 costing {0} with
## "Unearth {0}"; Shock, an instant costing {0} that deals 2 damage to any target, puts it
## into the graveyard.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")
const Step := MmTurn.Step
const Tag := AiTiming.Tag
const MOST_ANSWERS: int = 30


func test_unearth_is_tagged_before_attacking_and_waits_for_the_first_main_phase() -> void:
	var engine: MmEngine = _mutt_in_graveyard()
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision
	var index: int = Scenario.activate_index(decision, Scenario.card_in_graveyard(engine, engine.hero(), "Mutt"))
	assert_ne(index, -1)
	if index == -1:
		return

	assert_eq(AiTiming.tag_of_action(engine.game_state(), decision.actions[index]), Tag.BEFORE_ATTACKING)
	assert_true(AiTiming.is_in_window(engine.game_state(), engine.hero().id, Tag.BEFORE_ATTACKING))
	Scenario.pass_until_step(engine, Step.POSTCOMBAT_MAIN)
	assert_false(AiTiming.is_in_window(engine.game_state(), engine.hero().id, Tag.BEFORE_ATTACKING),
		"Too late to attack with it.")


func test_a_full_agent_unearths_it_and_attacks_with_it() -> void:
	var agent: AiAgent = AiAgent.new()
	var engine: MmEngine = _mutt_in_graveyard()

	# The Agent answers the Hero's decisions until attackers are declared; the Villain passes.
	var answers: int = 0
	while answers < MOST_ANSWERS and not engine.game_state().combat.has_declared_attackers() \
			and engine.game_state().step <= Step.DECLARE_ATTACKERS:
		var pending: MmPendingDecision = engine.pending_decision()
		if pending == null:
			break
		if pending.player_id != engine.hero().id:
			assert_eq(Scenario.pass_priority(engine), "")
			continue
		assert_eq(AiScenario.let_answer(engine, agent), "")
		answers += 1

	var mutt: int = Scenario.permanent_named(engine, engine.hero().id, "Mutt")
	assert_ne(mutt, -1, "Unearthed.")
	assert_true(engine.game_state().combat.attackers(engine.game_state()).has(mutt), "And attacking, with haste.")


## A 2/1 costing {0} with "Unearth {0}".
func _mutt() -> MmCardDefinition:
	var unearth: UnearthAbility = UnearthAbility.new()
	unearth.mana_cost = Scenario.mana_cost(0)
	var abilities: Array[MmAbility] = [unearth]
	return Scenario.creature("Mutt", 2, 1, abilities)


## The Hero in their precombat main phase of Game Turn 3, the Mutt Shocked into their
## graveyard and no other creature on the battlefield.
func _mutt_in_graveyard() -> MmEngine:
	var hand: Array[MmCardDefinition] = [Scenario.free_shock("Shock", 2)]
	var engine: MmEngine = Scenario.hero_main([_mutt()], hand)
	assert_not_null(engine, "No seed gave the needed hands.")
	var mutt: int = Scenario.permanent_named(engine, engine.hero().id, "Mutt")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Shock"), [MmReference.to_object(mutt)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	return engine
