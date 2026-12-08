extends GutTest
## The keyword "Overload [cost]" (CR 702.96, engine ADR 0126), as Rise and Shine has it:
## "Target noncreature artifact you control becomes a 0/0 artifact creature. Put four +1/+1
## counters on each artifact that became a creature this way." and "Overload {4}{U}{U}". Its
## card is offered a second cast from the hand, after the first, for its overload cost, an
## alternative cost (CR 118.9): that one spell has every "target" changed to "each", so it
## chooses no targets and affects everything it could have targeted. Rises are Rise and Shine
## as sorceries costing {0} with overload {0} unless costs are given; Elves tap for {W};
## Lamps, Relics and Idols are artifacts costing {0} that do nothing.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const CardType := MmCardTypes.CardType
const W: MmMana.Type = MmMana.Type.WHITE
const PLUS_ONE: MmCounter.Kind = MmCounter.Kind.PLUS_ONE_PLUS_ONE

## The setup _hero_main() last started from, for a replay.
var _setup: MmEncounterSetup = null


func test_the_hand_offers_it_for_its_mana_cost_and_then_overloaded() -> void:
	var engine: MmEngine = _hero_main([_lamp()], [Scenario.free_rise()])
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision

	assert_ne(Scenario.cast_index_overloaded(decision, _rise(engine), false), -1)
	assert_ne(Scenario.cast_index_overloaded(decision, _rise(engine)), -1, "CR 702.96a: offered after it.")
	assert_true(Scenario.cast_index_overloaded(decision, _rise(engine))
		> Scenario.cast_index_overloaded(decision, _rise(engine), false))


func test_with_no_noncreature_artifact_it_is_offered_only_overloaded() -> void:
	var engine: MmEngine = _hero_main([Scenario.elf()], [Scenario.free_rise()])
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision

	assert_eq(Scenario.cast_index_overloaded(decision, _rise(engine), false), -1, "CR 601.2c: no legal target.")
	assert_ne(Scenario.cast_index_overloaded(decision, _rise(engine)), -1, "CR 702.96b: overloaded, it needs no target.")


func test_with_too_little_mana_for_its_overload_cost_only_its_mana_cost_is_offered() -> void:
	var rise: MmCardDefinition = Scenario.free_rise("Rise", null, Scenario.mana_cost(3))
	var engine: MmEngine = _hero_main([Scenario.elf(), Scenario.elf(), _lamp()], [rise])
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision

	assert_ne(Scenario.cast_index_overloaded(decision, _rise(engine), false), -1)
	assert_eq(Scenario.cast_index_overloaded(decision, _rise(engine)), -1, "Two Elves can't pay {3}.")


func test_overloaded_each_noncreature_artifact_you_control_becomes_a_four_four_artifact_creature() -> void:
	var engine: MmEngine = _hero_main([_lamp(), _relic(), _servo()], [Scenario.free_rise()], [_idol()])
	var lamp: int = Scenario.permanent_named(engine, engine.hero().id, "Lamp")
	var relic: int = Scenario.permanent_named(engine, engine.hero().id, "Relic")
	var servo: int = Scenario.permanent_named(engine, engine.hero().id, "Servo")
	var idol: int = Scenario.permanent_named(engine, engine.villain().id, "Idol")

	assert_eq(engine.submit(Scenario.cast_index_overloaded(engine.pending_decision() as PriorityDecision, _rise(engine))), "")
	assert_false(engine.pending_decision() is ChooseTargetDecision, "CR 702.96b: it chooses no targets.")
	assert_eq(Scenario.resolve_stack(engine), "")

	for animated: int in [lamp, relic]:
		assert_true(Scenario.now(engine, animated).has_card_type(CardType.CREATURE))
		assert_eq(Scenario.pt(engine, animated), [4, 4], "Base 0/0 with four +1/+1 counters.")
	assert_eq(Scenario.counters_on(engine, servo, PLUS_ONE), 0, "It was a creature already.")
	assert_false(Scenario.now(engine, idol).has_card_type(CardType.CREATURE), "Not an artifact you control.")


func test_for_its_mana_cost_only_its_target_becomes_a_creature() -> void:
	var engine: MmEngine = _hero_main([_lamp(), _relic()], [Scenario.free_rise()])
	var lamp: int = Scenario.permanent_named(engine, engine.hero().id, "Lamp")
	var relic: int = Scenario.permanent_named(engine, engine.hero().id, "Relic")

	assert_eq(Scenario.cast(engine, _rise(engine), [MmReference.to_object(lamp)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.pt(engine, lamp), [4, 4])
	assert_false(Scenario.now(engine, relic).has_card_type(CardType.CREATURE))


func test_overloaded_it_costs_its_overload_cost_and_its_mana_value_is_still_its_mana_costs() -> void:
	var rise: MmCardDefinition = Scenario.free_rise("Rise", Scenario.mana_cost(1, [W]), Scenario.mana_cost(3, [W]))
	var engine: MmEngine = _hero_main(_elves(4, [_lamp()]), [rise])

	assert_eq(engine.submit(Scenario.cast_index_overloaded(engine.pending_decision() as PriorityDecision, _rise(engine))), "")

	var payment: PayManaDecision = engine.pending_decision() as PayManaDecision
	assert_not_null(payment)
	assert_eq([payment.remaining_generic, payment.remaining_symbols], [3, [W]], "CR 118.9: paid instead of {1}{W}.")
	assert_eq(Scenario.now(engine, Scenario.stack_ids(engine)[0]).mana_value(), 2, "CR 118.9c, 202.3.")
	assert_eq(Scenario.auto_pay(engine), "")


func test_cost_reductions_take_mana_off_its_overload_cost() -> void:
	var discount: MmCardDefinition = Scenario.creature("Discount", 1, 1, [Scenario.spells_cost_less(1, 0)])
	var rise: MmCardDefinition = Scenario.free_rise("Rise", Scenario.mana_cost(1, [W]), Scenario.mana_cost(3, [W]))
	var engine: MmEngine = _hero_main(_elves(3, [_lamp(), discount]), [rise])
	var lamp: int = Scenario.permanent_named(engine, engine.hero().id, "Lamp")

	assert_eq(Scenario.cast_overloaded(engine, _rise(engine)), "", "CR 601.2f: {1} less takes {3}{W} to {2}{W}, which three Elves pay.")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.pt(engine, lamp), [4, 4])


func test_a_copy_of_an_overloaded_spell_is_overloaded_too() -> void:
	# CR 707.10: a copy copies the choice of an alternative cost, so it affects each creature
	# too. A copy that kept "target" would have none chosen and do nothing.
	var growth: MmCardDefinition = Scenario.sorcery("Growth", Scenario.mana_cost(0), [Scenario.target(Scenario.of_type(CardType.CREATURE))],
		[Scenario.put_counters(PLUS_ONE, 1, Scenario.targeted(0))])
	growth.abilities.append(Scenario.overload())
	var engine: MmEngine = _hero_main([_bear()], [growth, Scenario.free_twin()], [_ogre()])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var ogre: int = Scenario.permanent_named(engine, engine.villain().id, "Ogre")

	assert_eq(Scenario.cast_overloaded(engine, Scenario.card_in_hand(engine, engine.hero(), "Growth")), "")
	var spell: int = Scenario.stack_ids(engine)[0]
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Twin"), [MmReference.to_object(spell)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, bear, PLUS_ONE), 2, "One from the copy, one from the spell.")
	assert_eq(Scenario.counters_on(engine, ogre, PLUS_ONE), 2)


func test_a_copy_and_a_replay_keep_it_overloaded() -> void:
	var engine: MmEngine = _hero_main([_lamp(), _relic()], [Scenario.free_rise()])
	assert_eq(Scenario.cast_overloaded(engine, _rise(engine)), "")

	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1))
	var replayed: MmEngine = MmEngine.replay(_setup, engine.decision_log())
	assert_eq(Scenario.resolve_stack(copy), "")

	for animated: String in ["Lamp", "Relic"]:
		assert_eq(Scenario.pt(copy, Scenario.permanent_named(copy, copy.hero().id, animated)), [4, 4], animated)
	assert_eq(replayed.fingerprint(), engine.fingerprint())


func test_it_is_saved_with_its_card_and_cast_overloaded_from_the_file() -> void:
	# A card loaded from its file holds its effects as parts of that file, each with a path of
	# its own, so the overloaded copy must still reach the continuous effects' targets.
	var path: String = "user://test_overload_cost.tres"
	assert_eq(ResourceSaver.save(Scenario.free_rise("Rise", null, Scenario.mana_cost(4, [MmMana.Type.BLUE, MmMana.Type.BLUE])), path), OK)
	var loaded: MmCardDefinition = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as MmCardDefinition
	DirAccess.remove_absolute(path)

	var overload: OverloadAbility = loaded.abilities[1] as OverloadAbility
	assert_eq([overload.mana_cost.generic, overload.mana_cost.symbols], [4, [MmMana.Type.BLUE, MmMana.Type.BLUE]])

	overload.mana_cost = Scenario.mana_cost(0)  # So that a hand of nothing but artifacts pays it.
	var engine: MmEngine = _hero_main([_lamp(), _relic()], [loaded])
	assert_eq(Scenario.cast_overloaded(engine, _rise(engine)), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	for animated: String in ["Lamp", "Relic"]:
		assert_eq(Scenario.pt(engine, Scenario.permanent_named(engine, engine.hero().id, animated)), [4, 4], animated)


func _rise(engine: MmEngine) -> int:
	return Scenario.card_in_hand(engine, engine.hero(), "Rise")


## [param count] Elves, then [param more].
func _elves(count: int, more: Array[MmCardDefinition] = []) -> Array[MmCardDefinition]:
	var elves: Array[MmCardDefinition] = []
	for index: int in count:
		elves.append(Scenario.elf())
	elves.append_array(more)
	return elves


func _lamp() -> MmCardDefinition:
	return Scenario.artifact("Lamp", [])


func _relic() -> MmCardDefinition:
	return Scenario.artifact("Relic", [])


func _idol() -> MmCardDefinition:
	return Scenario.artifact("Idol", [])


## A 1/1 artifact creature costing {0}.
func _servo() -> MmCardDefinition:
	var servo: MmCardDefinition = Scenario.creature("Servo", 1, 1)
	servo.card_types = [CardType.ARTIFACT, CardType.CREATURE]
	return servo


func _bear() -> MmCardDefinition:
	return Scenario.creature("Bear", 2, 2)


func _ogre() -> MmCardDefinition:
	return Scenario.creature("Ogre", 2, 4)


## The Hero's precombat main phase on Game Turn 3 with [param hero_permanents], holding
## [param hand], the Villain with [param villain_permanents].
func _hero_main(hero_permanents: Array[MmCardDefinition], hand: Array[MmCardDefinition],
		villain_permanents: Array[MmCardDefinition] = []) -> MmEngine:
	var none: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_permanents, villain_permanents, hand)
	_setup = setup
	var engine: MmEngine = Scenario.permanents_ready_with(setup, hero_permanents, villain_permanents, hand, none, 3,
		Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine
