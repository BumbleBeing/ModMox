extends GutTest
## "As an additional cost to cast this spell, you may [costs]" (CR 601.2b, 601.2f), as Voltage
## Surge's "you may sacrifice an artifact", and the keyword kicker (CR 702.33), "Kicker {1}",
## the same cost paid in mana: the card is offered a second cast from the hand that pays it,
## after the first, which pays nothing more, as a choice of additional costs is (engine ADR
## 0086's third addendum). "If this spell's additional cost was paid" and "If it was kicked"
## read which cast it was, from the spell (CR 702.33d), and a copy of it was paid for too
## (CR 707.10). Surge is an instant costing {0} that deals 2 damage to any target, or 4 once
## its "you may sacrifice an artifact" was paid; Clasm one that gains 1 life, or 10 once
## kicked, with kicker {1}. The Mana Rock is an artifact that taps for {W}{W}{W}.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const NO_CARDS: Array[MmCardDefinition] = []

## The setup _hero_main() last started from, for a replay.
var _setup: MmEncounterSetup = null


func test_without_an_artifact_only_the_cast_that_pays_nothing_more_is_offered() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2)], [_surge()])
	var surge: int = Scenario.card_in_hand(engine, engine.hero(), "Surge")
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision

	assert_ne(Scenario.cast_index_other_additional(decision, surge, false), -1)
	assert_eq(Scenario.cast_index_other_additional(decision, surge), -1, "No artifact to sacrifice.")


func test_with_an_artifact_both_casts_are_offered_the_first_before_the_other() -> void:
	var engine: MmEngine = _hero_main([_mana_rock()], [_surge()])
	var surge: int = Scenario.card_in_hand(engine, engine.hero(), "Surge")
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision

	var first: int = Scenario.cast_index_other_additional(decision, surge, false)
	var other: int = Scenario.cast_index_other_additional(decision, surge)

	assert_ne(first, -1)
	assert_eq(other, first + 1)


func test_the_first_cast_sacrifices_nothing_and_its_additional_cost_was_not_paid() -> void:
	var engine: MmEngine = _hero_main([_mana_rock()], [_surge()])
	var surge: int = Scenario.card_in_hand(engine, engine.hero(), "Surge")
	var rock: int = Scenario.permanent_named(engine, engine.hero().id, "Mana Rock")
	var life: int = engine.villain().life

	_cast(engine, surge, false)
	assert_false(engine.pending_decision() is ChoosePermanentsDecision, "Nothing to sacrifice.")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.villain().life, life - 2)
	assert_eq(Scenario.permanent_named(engine, engine.hero().id, "Mana Rock"), rock, "The Rock stays.")


func test_the_other_cast_sacrifices_an_artifact_and_its_additional_cost_was_paid() -> void:
	var engine: MmEngine = _hero_main([_mana_rock()], [_surge()])
	var surge: int = Scenario.card_in_hand(engine, engine.hero(), "Surge")
	var rock: int = Scenario.permanent_named(engine, engine.hero().id, "Mana Rock")
	var life: int = engine.villain().life

	_cast(engine, surge, true)
	var asked: ChoosePermanentsDecision = engine.pending_decision() as ChoosePermanentsDecision
	assert_not_null(asked, "The sacrifice is asked once the mana is paid (ADR 0086).")
	assert_eq(engine.submit([rock]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.villain().life, life - 4)
	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Mana Rock"), -1)


func test_a_kicked_spell_pays_its_kicker_mana_and_was_kicked() -> void:
	var engine: MmEngine = _hero_main([_mana_rock()], [_clasm()])
	var clasm: int = Scenario.card_in_hand(engine, engine.hero(), "Clasm")
	var life: int = engine.hero().life

	assert_eq(engine.submit(Scenario.cast_index_other_additional(engine.pending_decision() as PriorityDecision, clasm)), "")
	var paying: PayManaDecision = engine.pending_decision() as PayManaDecision
	assert_not_null(paying, "CR 702.33a: the kicker cost is paid with the mana cost.")
	assert_eq(paying.remaining_generic, 1)
	assert_eq(Scenario.auto_pay(engine), "")
	var on_stack: MmGameObject = engine.game_state().stack.objects().back()
	assert_eq(engine.game_state().characteristics_of(on_stack).mana_value(), 0, "CR 202.3: still its mana cost's.")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.hero().life, life + 10)


func test_a_spell_cast_without_its_kicker_was_not_kicked() -> void:
	var engine: MmEngine = _hero_main([_mana_rock()], [_clasm()])
	var clasm: int = Scenario.card_in_hand(engine, engine.hero(), "Clasm")
	var rock: int = Scenario.permanent_named(engine, engine.hero().id, "Mana Rock")
	var life: int = engine.hero().life

	_cast(engine, clasm, false)
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.hero().life, life + 1)
	assert_false(engine.game_state().object(rock).is_tapped, "No kicker paid.")


func test_without_the_kicker_mana_only_the_unkicked_cast_is_offered() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2)], [_clasm()])
	var clasm: int = Scenario.card_in_hand(engine, engine.hero(), "Clasm")
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision

	assert_ne(Scenario.cast_index_other_additional(decision, clasm, false), -1)
	assert_eq(Scenario.cast_index_other_additional(decision, clasm), -1, "No mana for the kicker.")


func test_a_copy_of_a_kicked_spell_was_kicked() -> void:
	var engine: MmEngine = _hero_main([_mana_rock()], [_clasm(), Scenario.free_twin()])
	var clasm: int = Scenario.card_in_hand(engine, engine.hero(), "Clasm")
	var life: int = engine.hero().life
	_cast(engine, clasm, true)
	var spell: int = Scenario.stack_ids(engine)[0]

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Twin"), [MmReference.to_object(spell)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.hero().life, life + 20, "CR 707.10: the copy has the choice of costs it was cast with.")


func test_a_spell_whose_additional_cost_is_not_optional_paid_it() -> void:
	var must: MmCardDefinition = _bonus_instant("Must", Scenario.additional_cost(_sacrifice_an_artifact()))
	var engine: MmEngine = _hero_main([_mana_rock()], [must])
	var life: int = engine.hero().life

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Must")), "")
	assert_eq(engine.submit([Scenario.permanent_named(engine, engine.hero().id, "Mana Rock")]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.hero().life, life + 10)


func test_simulation_copies_and_replays_know_the_kicker_was_paid() -> void:
	var engine: MmEngine = _hero_main([_mana_rock()], [_clasm()])
	var life: int = engine.hero().life
	_cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Clasm"), true)

	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1))
	var replayed: MmEngine = MmEngine.replay(_setup, engine.decision_log())

	assert_eq(replayed.fingerprint(), engine.fingerprint())
	assert_eq(Scenario.resolve_stack(copy), "")
	assert_eq(copy.hero().life, life + 10)


## Casts [param object_id] from the hand, paying its optional cost when [param paid], with the
## Villain as any target it has, and pays the mana.
func _cast(engine: MmEngine, object_id: int, paid: bool) -> void:
	assert_eq(engine.submit(Scenario.cast_index_other_additional(engine.pending_decision() as PriorityDecision, object_id, paid)), "")
	if engine.pending_decision() is ChooseTargetDecision:
		assert_eq(Scenario.choose_target(engine, MmReference.to_player(engine.villain().id)), "")
	assert_eq(Scenario.auto_pay(engine), "")


## An instant costing {0}: "As an additional cost to cast this spell, you may sacrifice an
## artifact. Surge deals 2 damage to any target. If this spell's additional cost was paid,
## Surge deals 4 damage instead."
func _surge() -> MmCardDefinition:
	var damage: InsteadEffect = Scenario.instead(Scenario.additional_cost_paid(),
		Scenario.deal_damage(2, Scenario.targeted(0)), Scenario.deal_damage(4, Scenario.targeted(0)))
	var definition: MmCardDefinition = Scenario.instant("Surge", Scenario.mana_cost(0), [Scenario.any_target()], [damage])
	definition.abilities.append(Scenario.optional_additional_cost(_sacrifice_an_artifact()))
	return definition


## An instant costing {0}: "Kicker {1}. You gain 1 life. If it was kicked, you gain 10 life
## instead."
func _clasm() -> MmCardDefinition:
	return _bonus_instant("Clasm", Scenario.kicker(Scenario.mana_cost(1)))


## An instant costing {0} with [param additional]: "You gain 1 life. If this spell's
## additional cost was paid, you gain 10 life instead."
func _bonus_instant(card_name: String, additional: AdditionalCostAbility) -> MmCardDefinition:
	var definition: MmCardDefinition = Scenario.instant(card_name, Scenario.mana_cost(0), [],
		[Scenario.instead(Scenario.additional_cost_paid(), Scenario.gain_life(1, Scenario.you()),
			Scenario.gain_life(10, Scenario.you()))])
	definition.abilities.append(additional)
	return definition


func _sacrifice_an_artifact() -> Array[MmCost]:
	return [Scenario.sacrifice_permanents(1, Scenario.of_type(MmCardTypes.CardType.ARTIFACT))]


## An artifact costing {0}: "{T}: Add {W}{W}{W}."
func _mana_rock() -> MmCardDefinition:
	return Scenario.artifact("Mana Rock", [Scenario.tap_for_mana(MmMana.Type.WHITE, 3)])


## The Hero in their main phase of Game Turn 3 with [param permanents] on the battlefield,
## holding [param hand].
func _hero_main(permanents: Array[MmCardDefinition], hand: Array[MmCardDefinition]) -> MmEngine:
	var setup: MmEncounterSetup = Scenario.combat_setup(permanents, NO_CARDS, hand)
	_setup = setup
	var engine: MmEngine = Scenario.permanents_ready_with(setup, permanents, NO_CARDS, hand, NO_CARDS, 3,
		Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
