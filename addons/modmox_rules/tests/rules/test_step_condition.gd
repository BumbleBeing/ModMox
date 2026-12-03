extends GutTest
## "During your end step" (CR 513.1), as Closing Statement's "This spell costs {2} less to
## cast during your end step.": a condition true only in that step of that player's turn,
## here on a cost reduction (engine ADR 0050's fifth addendum). Verdict is an instant costing
## {3}{W} with that reduction, "You gain 1 life."; Elves tap for {W}.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const W: MmMana.Type = MmMana.Type.WHITE


func test_two_elves_cast_it_in_your_end_step_but_not_your_main_phase() -> void:
	var engine: MmEngine = _hero_main()

	assert_false(Scenario.offers_cast(engine, _verdict(engine)), "{3}{W} is more than two Elves pay.")
	assert_eq(Scenario.pass_until_step(engine, Step.END), "")
	assert_true(Scenario.offers_cast(engine, _verdict(engine)), "{1}{W} is not.")
	var life: int = engine.hero().life
	assert_eq(Scenario.cast(engine, _verdict(engine)), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(engine.hero().life, life + 1)


func test_it_costs_its_whole_mana_cost_in_an_opponents_end_step() -> void:
	var engine: MmEngine = _hero_main()

	assert_eq(Scenario.autoplay(engine, func(running: MmEngine) -> bool:
		return running.game_state().game_turn == 4 and running.game_state().step == Step.END \
			and running.pending_decision() is PriorityDecision and running.pending_decision().player_id == running.hero().id), "")

	assert_false(Scenario.offers_cast(engine, _verdict(engine)), "It is not the Hero's end step.")


func test_it_is_true_only_in_that_step_of_that_players_turn() -> void:
	var engine: MmEngine = _hero_main()
	var hero: MmEffectContext = MmEffectContext.new(engine.hero().id, 0)
	var villain: MmEffectContext = MmEffectContext.new(engine.villain().id, 0)
	var yours: StepCondition = _your_end_step()

	assert_false(yours.is_true(engine.game_state(), hero), "The Hero's main phase.")
	assert_eq(Scenario.pass_until_step(engine, Step.END), "")
	assert_true(yours.is_true(engine.game_state(), hero))
	assert_false(yours.is_true(engine.game_state(), villain), "Not the Villain's turn.")


## "during your end step"
func _your_end_step() -> StepCondition:
	var condition: StepCondition = StepCondition.new()
	condition.step = Step.END
	condition.whose = MmTrigger.Whose.YOU
	return condition


func _verdict(engine: MmEngine) -> int:
	return Scenario.card_in_hand(engine, engine.hero(), "Verdict")


## The Hero's precombat main phase on Game Turn 3, with two Elves and a Verdict in hand.
func _hero_main() -> MmEngine:
	var verdict: MmCardDefinition = Scenario.instant("Verdict", Scenario.mana_cost(3, [W]), [], [Scenario.gain_life(1, Scenario.you())])
	verdict.abilities.push_front(Scenario.cost_reduction_if(2, _your_end_step()))
	var elves: Array[MmCardDefinition] = [Scenario.elf(), Scenario.elf()]
	var hand: Array[MmCardDefinition] = [verdict]
	var engine: MmEngine = Scenario.hero_main(elves, hand)
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine
