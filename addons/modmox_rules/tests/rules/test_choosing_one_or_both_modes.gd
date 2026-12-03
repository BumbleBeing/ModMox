extends GutTest
## "Choose one or both —" (CR 700.2, 601.2b, engine ADR 0046's addendum): a modal spell with
## [member SpellAbility.most_modes] 2 asks a ChooseModeDecision whose [member
## ChooseModeDecision.most] is 2, answered with the entries of the modes chosen. The chosen
## modes are kept on the spell in printed order (CR 608.2c), their targets are asked in that
## order, and each mode's targets are numbered from 0 among its own, as a mode of a "choose
## one" spell's are. A mode that could not have its targets chosen is left out, and when only
## one mode is left it is chosen without asking. Settle is an instant costing {0}: "Choose one
## or both — • Settle deals 2 damage to target creature you don't control. • Put a +1/+1
## counter on target creature you control."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const PLUS_ONE := MmCounter.Kind.PLUS_ONE_PLUS_ONE


func test_the_mode_decision_may_choose_both() -> void:
	var engine: MmEngine = _engine()

	assert_eq(_cast_settle(engine), "")

	var decision: ChooseModeDecision = engine.pending_decision() as ChooseModeDecision
	assert_not_null(decision, "CR 601.2b: the modes are chosen first.")
	assert_eq(decision.modes, [0, 1])
	assert_eq(decision.most, 2)


func test_choosing_both_asks_each_modes_target_in_printed_order_and_does_both() -> void:
	var engine: MmEngine = _engine()
	assert_eq(_cast_settle(engine), "")

	assert_eq(engine.submit([1, 0]), "", "Given in any order.")

	assert_eq(_stack_view(engine).chosen_modes, [0, 1], "CR 608.2c: kept in printed order.")
	var first: ChooseTargetDecision = engine.pending_decision() as ChooseTargetDecision
	assert_not_null(first)
	assert_eq(_ids_of(first.candidates), [_ogre(engine)], "The first mode's target first: a creature you don't control.")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(_ogre(engine))), "")
	var second: ChooseTargetDecision = engine.pending_decision() as ChooseTargetDecision
	assert_not_null(second)
	assert_eq(_ids_of(second.candidates), [_bears(engine)], "Then the second's: a creature you control.")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(_bears(engine))), "")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.damage_on(engine, _ogre(engine)), 2)
	assert_eq(Scenario.counters_on(engine, _bears(engine), PLUS_ONE), 1,
		"The second mode's own first target, though it is the spell's second.")


func test_choosing_one_does_only_that_mode() -> void:
	var engine: MmEngine = _engine()
	assert_eq(_cast_settle(engine), "")

	assert_eq(engine.submit([1]), "")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(_bears(engine))), "")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, _bears(engine), PLUS_ONE), 1)
	assert_eq(Scenario.damage_on(engine, _ogre(engine)), 0, "The first mode was not chosen.")


func test_no_mode_too_many_or_one_mode_twice_is_refused() -> void:
	var engine: MmEngine = _engine()
	assert_eq(_cast_settle(engine), "")

	assert_ne(engine.submit([]), "", "CR 700.2: at least one.")
	assert_ne(engine.submit([0, 1, 0]), "")
	assert_ne(engine.submit([0, 0]), "", "CR 700.2d: never the same mode twice.")
	assert_ne(engine.submit([2]), "")
	assert_ne(engine.submit(0), "", "An Array of entries, as it may choose more than one.")
	assert_true(engine.pending_decision() is ChooseModeDecision, "Still asked.")


func test_a_mode_with_no_legal_target_is_left_out_and_the_other_chosen_without_asking() -> void:
	var engine: MmEngine = _engine(false)

	assert_eq(_cast_settle(engine), "")

	assert_true(engine.pending_decision() is ChooseTargetDecision, "CR 700.2a: no creature you don't control.")
	assert_eq(_stack_view(engine).chosen_modes, [1])


func test_with_one_modes_target_gone_the_other_mode_still_happens() -> void:
	# CR 608.2b: the spell resolves while any target is still legal.
	var engine: MmEngine = _engine()
	assert_eq(_cast_settle(engine), "")
	assert_eq(engine.submit([0, 1]), "")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(_ogre(engine))), "")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(_bears(engine))), "")
	assert_eq(Scenario.auto_pay(engine), "")

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Banish"),
		[MmReference.to_object(_ogre(engine))]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, _bears(engine), PLUS_ONE), 1)


# --- Helpers ---------------------------------------------------------------------------


func _settle() -> MmCardDefinition:
	var settle: MmCardDefinition = Scenario.free_modal("Settle", [
		Scenario.ability_mode([Scenario.target(Scenario.creature_you_dont_control())],
			[Scenario.deal_damage(2, Scenario.targeted(0))]),
		Scenario.ability_mode([Scenario.target(Scenario.creature_you_control())],
			[Scenario.put_counters(PLUS_ONE, 1, Scenario.targeted(0))]),
	])
	(settle.abilities[0] as SpellAbility).most_modes = 2
	return settle


## Begins casting Settle from the Hero's hand.
func _cast_settle(engine: MmEngine) -> String:
	return engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision,
		Scenario.card_in_hand(engine, engine.hero(), "Settle")))


func _ids_of(candidates: Array[MmReference]) -> Array[int]:
	var ids: Array[int] = []
	for candidate: MmReference in candidates:
		ids.append(candidate.id)
	return ids


func _bears(engine: MmEngine) -> int:
	return Scenario.permanent_named(engine, engine.hero().id, "Bears")


func _ogre(engine: MmEngine) -> int:
	return Scenario.permanent_named(engine, engine.villain().id, "Ogre")


## The Hero's view of the top of the stack.
func _stack_view(engine: MmEngine) -> MmObjectView:
	return engine.view_for(engine.hero()).stack.back()


func _engine(with_ogre: bool = true) -> MmEngine:
	var villain: Array[MmCardDefinition] = []
	if with_ogre:
		villain.append(Scenario.creature("Ogre", 3, 3))
	var engine: MmEngine = Scenario.combat_ready([Scenario.creature("Bears", 2, 2)], villain,
		[_settle(), Scenario.exile_spell("Banish")])
	assert_not_null(engine, "No seed gave the needed hand.")
	Scenario.declare_attackers(engine, [])
	Scenario.pass_until_step(engine, MmTurn.Step.POSTCOMBAT_MAIN)
	return engine
