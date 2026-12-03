extends GutTest
## "Remove a +1/+1 counter from a creature you control" as a cost (CR 118.3, 122.8), as
## Bolrac-Clan Crusher's says (engine ADR 0076's addendum): a RemoveCountersCost with a filter.
## The payer chooses which of the creatures they control with enough such counters loses
## them, as a sacrifice cost is chosen; without a filter it is still "from this permanent".
## Crusher is a 4/4 costing {0}: "{T}, Remove a +1/+1 counter from a creature you control:
## This creature deals 2 damage to any target." Hydra and Ox are 2/2s costing {0} that each
## enter with a +1/+1 counter.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")


func test_with_no_counter_anywhere_it_cannot_be_activated() -> void:
	var engine: MmEngine = Scenario.hero_main([_crusher(), Scenario.creature("Bear", 2, 2)], [])
	assert_not_null(engine)
	var crusher: int = Scenario.permanent_named(engine, engine.hero().id, "Crusher")

	assert_eq(Scenario.activate_index(engine.pending_decision() as PriorityDecision, crusher), -1)


func test_with_two_creatures_carrying_counters_you_choose_which_loses_one() -> void:
	var engine: MmEngine = Scenario.hero_main([_crusher(), _with_a_counter("Hydra"), _with_a_counter("Ox")], [])
	assert_not_null(engine)
	var crusher: int = Scenario.permanent_named(engine, engine.hero().id, "Crusher")
	var hydra: int = Scenario.permanent_named(engine, engine.hero().id, "Hydra")
	var ox: int = Scenario.permanent_named(engine, engine.hero().id, "Ox")
	var life: int = engine.villain().life

	assert_eq(Scenario.activate(engine, crusher, [MmReference.to_player(engine.villain().id)]), "")

	var asked: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision
	assert_not_null(asked, "It asks which creature loses the counter.")
	assert_eq(asked.purpose, ChoosePermanentsDecision.Purpose.REMOVE_COUNTERS)
	var carrying: Array[int] = [hydra, ox]
	carrying.sort()
	assert_eq(asked.candidate_ids, carrying, "Not the Crusher, which has none.")
	assert_eq(engine.submit([ox]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, ox, MmCounter.Kind.PLUS_ONE_PLUS_ONE), 0)
	assert_eq(Scenario.counters_on(engine, hydra, MmCounter.Kind.PLUS_ONE_PLUS_ONE), 1)
	assert_eq(engine.villain().life, life - 2)


func test_an_opponents_creature_with_a_counter_is_not_yours_to_take_it_from() -> void:
	var engine: MmEngine = Scenario.hero_main([_crusher()], [], [_with_a_counter("Hydra")])
	assert_not_null(engine)
	var crusher: int = Scenario.permanent_named(engine, engine.hero().id, "Crusher")

	assert_eq(Scenario.activate_index(engine.pending_decision() as PriorityDecision, crusher), -1)


func test_with_one_creature_carrying_one_it_is_the_one_offered() -> void:
	var engine: MmEngine = Scenario.hero_main([_crusher(), _with_a_counter("Hydra")], [])
	assert_not_null(engine)
	var crusher: int = Scenario.permanent_named(engine, engine.hero().id, "Crusher")
	var hydra: int = Scenario.permanent_named(engine, engine.hero().id, "Hydra")

	assert_eq(Scenario.activate(engine, crusher, [MmReference.to_player(engine.villain().id)]), "")

	var asked: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision
	assert_not_null(asked)
	assert_eq(asked.candidate_ids, [hydra] as Array[int])
	assert_eq(engine.submit([hydra]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.counters_on(engine, hydra, MmCounter.Kind.PLUS_ONE_PLUS_ONE), 0)


# --- Helpers ---------------------------------------------------------------------------


func _crusher() -> MmCardDefinition:
	var remove: RemoveCountersCost = RemoveCountersCost.new()
	remove.filter = Scenario.all_of([Scenario.of_type(MmCardTypes.CardType.CREATURE), ControlledByFilter.new()])
	var costs: Array[MmCost] = [TapCost.new(), remove]
	var effects: Array[MmEffect] = [Scenario.deal_damage(2, Scenario.targeted(0))]
	var targets: Array[TargetRequirement] = [Scenario.any_target()]
	return Scenario.creature("Crusher", 4, 4, [Scenario.activated(Scenario.mana_cost(0), costs, effects, targets)])


func _with_a_counter(card_name: String) -> MmCardDefinition:
	return Scenario.creature(card_name, 2, 2, [Scenario.enters_with_counters(Scenario.constant(1))])
