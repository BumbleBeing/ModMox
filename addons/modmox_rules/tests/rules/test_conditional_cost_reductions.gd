extends GutTest
## A cost reduction with a condition (CR 601.2f, 118.7a, engine ADR 0050's addendum):
## Gigastorm Titan's "This spell costs {3} less to cast if you've cast another spell this
## turn." It takes its generic mana off only while the condition is true as the cast begins,
## and the spell is offered only when the cost then to pay can be paid. Titans are 4/4s
## costing {4}{W}; Elves tap for {W}; a Gift is an instant costing {0}, "You gain 1 life."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const W: MmMana.Type = MmMana.Type.WHITE

## The setup _hero_main() last started from, for a replay.
var _setup: MmEncounterSetup = null


func test_as_the_first_spell_of_the_turn_it_costs_its_whole_mana_cost() -> void:
	var engine: MmEngine = _hero_main(5)

	engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, _titan(engine)))

	var payment: PayManaDecision = engine.pending_decision() as PayManaDecision
	assert_not_null(payment)
	assert_eq([payment.remaining_generic, payment.remaining_symbols], [4, [W]], "No spell cast yet: nothing comes off.")


func test_after_another_spell_it_costs_three_generic_mana_less() -> void:
	var engine: MmEngine = _hero_main(5)
	assert_eq(_cast_gift(engine), "")

	engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, _titan(engine)))

	var payment: PayManaDecision = engine.pending_decision() as PayManaDecision
	assert_not_null(payment)
	assert_eq([payment.remaining_generic, payment.remaining_symbols], [1, [W]], "CR 601.2f: {4}{W} less {3} is {1}{W}.")


func test_two_elves_cast_it_only_once_another_spell_was_cast() -> void:
	var engine: MmEngine = _hero_main(2)

	assert_false(Scenario.offers_cast(engine, _titan(engine)), "{4}{W} is more than two Elves pay.")
	assert_eq(_cast_gift(engine), "")
	assert_true(Scenario.offers_cast(engine, _titan(engine)), "{1}{W} is not.")
	assert_eq(Scenario.cast(engine, _titan(engine)), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_ne(Scenario.permanent_named(engine, engine.hero().id, "Titan"), -1)


func test_the_titan_never_counts_as_the_other_spell() -> void:
	# The cost is fixed before the Titan is cast (CR 601.2f, 601.2i), so its own cast never
	# counts toward "another spell", in the hand or on the stack.
	var engine: MmEngine = _hero_main(5)
	var card: MmGameObject = engine.game_state().object(_titan(engine))
	var ability: CostReductionAbility = engine.game_state().characteristics_of(card).abilities[0] as CostReductionAbility

	assert_eq(ability.reduction(engine.game_state(), card, engine.hero().id).generic, 0)
	assert_eq(Scenario.cast(engine, _titan(engine)), "")
	var spell: MmGameObject = engine.game_state().object(Scenario.stack_ids(engine)[0])
	assert_eq(ability.reduction(engine.game_state(), spell, engine.hero().id).generic, 0, "Cast now, it is the only spell.")


func test_its_mana_value_is_unchanged() -> void:
	var engine: MmEngine = _hero_main(2)
	assert_eq(_cast_gift(engine), "")

	var card: MmGameObject = engine.game_state().object(_titan(engine))

	assert_eq(engine.game_state().characteristics_of(card).mana_value(), 5, "CR 202.3: only the mana cost counts.")


func test_a_copy_and_a_replay_pay_the_reduced_cost() -> void:
	var engine: MmEngine = _hero_main(2)
	assert_eq(_cast_gift(engine), "")
	engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, _titan(engine)))

	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1))
	var replayed: MmEngine = MmEngine.replay(_setup, engine.decision_log())

	var payment: PayManaDecision = copy.pending_decision() as PayManaDecision
	assert_not_null(payment)
	assert_eq([payment.remaining_generic, payment.remaining_symbols], [1, [W]])
	assert_eq(replayed.fingerprint(), engine.fingerprint())


func test_a_dueling_titan_costs_less_after_an_instant_that_has_resolved() -> void:
	# Engine ADR 0050's fourth addendum: "if you've cast another instant or sorcery spell this
	# turn", the Gift matched as it was cast, though it has left the stack since.
	var engine: MmEngine = _dueling_main("Gift")
	assert_eq(_cast_gift(engine), "")

	engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, _dueling_titan(engine)))

	var payment: PayManaDecision = engine.pending_decision() as PayManaDecision
	assert_not_null(payment)
	assert_eq([payment.remaining_generic, payment.remaining_symbols], [1, [W]])


func test_a_dueling_titan_costs_less_after_a_sorcery_in_a_copy_and_a_replay_too() -> void:
	var engine: MmEngine = _dueling_main("Study")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Study")), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, _dueling_titan(engine)))

	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1))
	var replayed: MmEngine = MmEngine.replay(_setup, engine.decision_log())
	for paying: MmEngine in [engine, copy]:
		var payment: PayManaDecision = paying.pending_decision() as PayManaDecision
		assert_not_null(payment)
		assert_eq([payment.remaining_generic, payment.remaining_symbols], [1, [W]])
	assert_eq(replayed.fingerprint(), engine.fingerprint())


func test_a_dueling_titan_costs_its_whole_mana_cost_after_a_creature_spell_only() -> void:
	var engine: MmEngine = _dueling_main("Squire")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Squire")), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, _dueling_titan(engine)))

	var payment: PayManaDecision = engine.pending_decision() as PayManaDecision
	assert_not_null(payment)
	assert_eq([payment.remaining_generic, payment.remaining_symbols], [4, [W]], "A creature spell is not an instant or sorcery.")


func test_last_turns_instant_makes_a_dueling_titan_cost_no_less() -> void:
	var engine: MmEngine = _dueling_main("Gift")
	assert_eq(_cast_gift(engine), "")

	assert_eq(Scenario.play_until_step(engine, 5, Step.PRECOMBAT_MAIN), "")

	engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, _dueling_titan(engine)))
	var payment: PayManaDecision = engine.pending_decision() as PayManaDecision
	assert_not_null(payment)
	assert_eq([payment.remaining_generic, payment.remaining_symbols], [4, [W]], "\"This turn\" is over.")


func test_a_dueling_instant_never_counts_itself() -> void:
	# CR 601.2f, 601.2i: its cost is fixed before it is cast, and once cast it is still not
	# "another" instant.
	var engine: MmEngine = _strike_main()
	var card: MmGameObject = engine.game_state().object(Scenario.card_in_hand(engine, engine.hero(), "Strike"))
	var ability: CostReductionAbility = engine.game_state().characteristics_of(card).abilities[0] as CostReductionAbility

	assert_eq(ability.reduction(engine.game_state(), card, engine.hero().id).generic, 0)
	assert_eq(Scenario.cast(engine, card.id), "")
	var spell: MmGameObject = engine.game_state().object(Scenario.stack_ids(engine)[0])
	assert_eq(ability.reduction(engine.game_state(), spell, engine.hero().id).generic, 0, "Cast now, it is the only instant.")


## "If you've cast another instant or sorcery spell this turn" (engine ADR 0050's fourth
## addendum), as Mage Duel says.
func _another_instant_or_sorcery() -> CastAnotherSpellThisTurnCondition:
	var condition: CastAnotherSpellThisTurnCondition = CastAnotherSpellThisTurnCondition.new()
	condition.filter = Scenario.any_of([Scenario.of_type(MmCardTypes.CardType.INSTANT), Scenario.of_type(MmCardTypes.CardType.SORCERY)])
	return condition


func _dueling_titan(engine: MmEngine) -> int:
	return Scenario.card_in_hand(engine, engine.hero(), "Dueling Titan")


func _titan(engine: MmEngine) -> int:
	return Scenario.card_in_hand(engine, engine.hero(), "Titan")


## Casts the Gift and lets it resolve.
func _cast_gift(engine: MmEngine) -> String:
	var error: String = Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Gift"))
	return error if error != "" else Scenario.resolve_stack(engine)


## The Hero's precombat main phase on Game Turn 3, with [param elves] Elves and a Titan and a
## Gift in hand.
func _hero_main(elves: int) -> MmEngine:
	var gift: MmCardDefinition = Scenario.instant("Gift", Scenario.mana_cost(0), [], [Scenario.gain_life(1, Scenario.you())])
	return _main_holding(elves, [Scenario.titan(), gift])


## The Hero's precombat main phase on Game Turn 3, with five Elves and in hand a Dueling Titan,
## a Titan whose reduction waits for another instant or sorcery spell, and [param other]: a
## Gift (an instant costing {0}, "You gain 1 life."), a Study (the same as a sorcery) or a
## Squire (a 1/1 creature costing {0}).
func _dueling_main(other: String) -> MmEngine:
	var dueling: MmCardDefinition = Scenario.titan("Dueling Titan")
	(dueling.abilities[0] as CostReductionAbility).condition = _another_instant_or_sorcery()
	var others: Dictionary[String, MmCardDefinition] = {
		"Gift": Scenario.instant("Gift", Scenario.mana_cost(0), [], [Scenario.gain_life(1, Scenario.you())]),
		"Study": Scenario.sorcery("Study", Scenario.mana_cost(0), [], [Scenario.gain_life(1, Scenario.you())]),
		"Squire": Scenario.creature("Squire", 1, 1),
	}
	return _main_holding(5, [dueling, others[other]])


## The Hero's precombat main phase on Game Turn 3, with five Elves and a Strike in hand: an
## instant costing {4}{W} whose reduction waits for another instant or sorcery spell, "You
## gain 1 life."
func _strike_main() -> MmEngine:
	var strike: MmCardDefinition = Scenario.instant("Strike", Scenario.mana_cost(4, [W]), [], [Scenario.gain_life(1, Scenario.you())])
	strike.abilities.push_front(Scenario.cost_reduction_if(3, _another_instant_or_sorcery()))
	return _main_holding(5, [strike])


## The Hero's precombat main phase on Game Turn 3, with [param elves] Elves and [param hand]
## in hand.
func _main_holding(elves: int, hand: Array[MmCardDefinition]) -> MmEngine:
	var none: Array[MmCardDefinition] = []
	var permanents: Array[MmCardDefinition] = []
	for index: int in elves:
		permanents.append(Scenario.elf())
	var setup: MmEncounterSetup = Scenario.combat_setup(permanents, none, hand)
	_setup = setup
	var engine: MmEngine = Scenario.permanents_ready_with(setup, permanents, none, hand, none, 3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine
