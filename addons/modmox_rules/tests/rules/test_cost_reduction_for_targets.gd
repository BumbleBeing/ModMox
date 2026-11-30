extends GutTest
## A cost reduction whose condition reads the spell's own targets (TargetsCondition), as
## Luminous Rebuke's "This spell costs {3} less to cast if it targets a tapped creature." The
## total cost is fixed once targets are chosen (CR 601.2c, 601.2f, engine ADR 0050's second
## addendum), so the reduction is taken off then; the spell is offered while some legal target
## would earn it, and a target that doesn't leaves the full cost, rewound if it can't be paid
## (ADR 0015). Its mana value never changes (CR 202.3).

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const W: MmMana.Type = MmMana.Type.WHITE


func test_it_is_offered_with_two_mana_only_while_a_tapped_creature_can_be_targeted() -> void:
	var engine: MmEngine = _hero_main([Scenario.elf(), Scenario.elf()], [Scenario.creature("Rival", 2, 2)],
		[Scenario.rebuke(), Scenario.free_tap("Tapper")])
	var rebuke: int = Scenario.card_in_hand(engine, engine.hero(), "Rebuke")

	var before: bool = Scenario.offers_cast(engine, rebuke)
	Scenario.cast_and_resolve(engine, "Tapper", [MmReference.to_object(Scenario.permanent_named(engine, engine.villain().id, "Rival"))])

	assert_false(before, "Without a tapped creature, two mana can't pay {4}{W}.")
	assert_true(Scenario.offers_cast(engine, rebuke), "With one, {1}{W} can be paid.")


func test_targeting_a_tapped_creature_it_costs_three_less() -> void:
	var engine: MmEngine = _hero_main([Scenario.elf(), Scenario.elf()], [Scenario.creature("Rival", 2, 2)],
		[Scenario.rebuke(), Scenario.free_tap("Tapper")])
	var villain: MmPlayer = engine.villain()
	var rival: MmReference = MmReference.to_object(Scenario.permanent_named(engine, villain.id, "Rival"))
	Scenario.cast_and_resolve(engine, "Tapper", [rival])
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision
	assert_eq(engine.submit(Scenario.cast_index(decision, Scenario.card_in_hand(engine, engine.hero(), "Rebuke"))), "")

	assert_eq(Scenario.choose_target(engine, rival), "")

	var paying: PayManaDecision = engine.pending_decision() as PayManaDecision
	assert_not_null(paying)
	assert_eq([paying.remaining_generic, paying.remaining_symbols], [1, [W]], "{4}{W} less {3} is {1}{W}.")
	assert_eq(Scenario.auto_pay(engine), "")
	Scenario.resolve_stack(engine)
	assert_ne(Scenario.card_in_graveyard(engine, villain, "Rival"), -1, "Destroy target creature.")


func test_targeting_an_untapped_creature_it_costs_full_and_its_mana_value_stays() -> void:
	var engine: MmEngine = _hero_main([Scenario.mana_bird(), Scenario.elf(), Scenario.elf()], [Scenario.creature("Ogre", 3, 3)],
		[Scenario.rebuke()])
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision
	assert_eq(engine.submit(Scenario.cast_index(decision, Scenario.card_in_hand(engine, engine.hero(), "Rebuke"))), "")

	assert_eq(Scenario.choose_target(engine, MmReference.to_object(Scenario.permanent_named(engine, engine.villain().id, "Ogre"))), "")

	var paying: PayManaDecision = engine.pending_decision() as PayManaDecision
	assert_not_null(paying)
	assert_eq([paying.remaining_generic, paying.remaining_symbols], [4, [W]], "An untapped creature earns nothing.")
	var spell: MmGameObject = engine.game_state().object(Scenario.stack_ids(engine)[0])
	assert_eq(engine.game_state().characteristics_of(spell).mana_value(), 5, "CR 202.3: its mana value is its mana cost's.")


func test_an_untapped_target_it_cant_pay_for_rewinds_the_cast() -> void:
	var engine: MmEngine = _hero_main([Scenario.elf(), Scenario.elf()],
		[Scenario.creature("Rival", 2, 2), Scenario.creature("Ogre", 3, 3)], [Scenario.rebuke(), Scenario.free_tap("Tapper")])
	var villain: MmPlayer = engine.villain()
	Scenario.cast_and_resolve(engine, "Tapper", [MmReference.to_object(Scenario.permanent_named(engine, villain.id, "Rival"))])
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision
	assert_eq(engine.submit(Scenario.cast_index(decision, Scenario.card_in_hand(engine, engine.hero(), "Rebuke"))), "")

	Scenario.choose_target(engine, MmReference.to_object(Scenario.permanent_named(engine, villain.id, "Ogre")))
	var owed: PayManaDecision = engine.pending_decision() as PayManaDecision
	Scenario.auto_pay(engine)

	assert_not_null(owed)
	assert_eq(owed.remaining_generic, 4, "An untapped creature earns nothing.")
	assert_true(engine.pending_decision() is PriorityDecision, "ADR 0015: two Elves can't pay {4}{W}, so the cast is rewound.")
	assert_ne(Scenario.card_in_hand(engine, engine.hero(), "Rebuke"), -1, "Back in hand.")
	assert_ne(Scenario.permanent_named(engine, villain.id, "Ogre"), -1)


func test_the_condition_is_false_before_any_target_is_chosen() -> void:
	var engine: MmEngine = _hero_main([], [], [Scenario.rebuke()])
	var rebuke: int = Scenario.card_in_hand(engine, engine.hero(), "Rebuke")
	var condition: TargetsCondition = TargetsCondition.new()
	condition.filter = IsTappedFilter.new()

	assert_false(condition.is_true(engine.game_state(), MmEffectContext.new(engine.hero().id, rebuke)), "A card in hand targets nothing.")


func _hero_main(hero_permanents: Array[MmCardDefinition], villain_permanents: Array[MmCardDefinition],
		hero_extras: Array[MmCardDefinition]) -> MmEngine:
	var no_cards: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_permanents, villain_permanents, hero_extras)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, hero_permanents, villain_permanents, hero_extras, no_cards, 3,
		Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
