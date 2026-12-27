extends GutTest
## Dividing among targets (CR 601.2d, engine ADR 0115): as a spell is cast, once the targets
## of its divided requirement are chosen, its caster divides the amount among them, each
## given at least one. The spell keeps the division, and each target gets its share as it
## resolves; a target gone by then loses its share (CR 608.2b).
## A Storm is Storm the Seedcore's first sentence as a sorcery costing {0}: "Distribute four
## +1/+1 counters among up to four target creatures you control." An Onslaught is Monstrous
## Onslaught costing {0}: "This spell deals X damage divided as you choose among any number of
## target creatures, where X is the greatest power among creatures you control as you cast
## this spell."
## A triggered ability divides the same way as it is put on the stack (CR 603.3d, engine
## ADR 0115's second addendum).
## A Forked Bolt is Forked Bolt costing {0}: "Forked Bolt deals 2 damage divided as you choose
## among one or two targets." Its targets are any target, so players may be among them
## (CR 115.4, engine ADR 0115's third addendum). A Caller is a 2/2 after Quirion Beastcaller's dies trigger:
## "When this creature dies, distribute X +1/+1 counters among any number of target creatures
## you control, where X is the number of +1/+1 counters on this creature."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const PLUS_ONE: MmCounter.Kind = MmCounter.Kind.PLUS_ONE_PLUS_ONE


func test_three_targets_are_asked_a_division_with_one_each_that_adds_up() -> void:
	var engine: MmEngine = _hero_main([_bears(), _elves(), _spider()], [], [Scenario.free_storm()])
	var bears: int = _hero_permanent(engine, "Bears")
	var elves: int = _hero_permanent(engine, "Elves")
	var spider: int = _hero_permanent(engine, "Spider")
	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, _hand(engine, "Storm"))), "")
	assert_eq(Scenario.choose_targets(engine, [_ref(elves), _ref(bears), _ref(spider)]), "")

	var division: DivideAmongTargetsDecision = engine.pending_decision() as DivideAmongTargetsDecision
	assert_not_null(division)
	if division == null:
		return
	assert_eq(division.amount, 4)
	assert_eq(division.targets.map(func(reached: MmReference) -> int: return reached.id), [elves, bears, spider], "In the order chosen.")
	assert_false(division.is_damage)
	assert_ne(engine.submit([4, 0, 0]), "", "CR 601.2d: each target gets at least one.")
	assert_ne(engine.submit([1, 1, 1]), "", "All four are divided.")
	assert_ne(engine.submit([2, 2]), "", "One share for each target.")
	assert_eq(engine.submit([2, 1, 1]), "")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq([Scenario.counters_on(engine, elves, PLUS_ONE), Scenario.counters_on(engine, bears, PLUS_ONE),
		Scenario.counters_on(engine, spider, PLUS_ONE)], [2, 1, 1])


func test_one_target_is_given_it_all_unasked() -> void:
	var engine: MmEngine = _hero_main([_bears(), _elves()], [], [Scenario.free_storm()])
	var bears: int = _hero_permanent(engine, "Bears")

	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, _hand(engine, "Storm"))), "")
	assert_eq(Scenario.choose_targets(engine, [_ref(bears)]), "")
	assert_false(engine.pending_decision() is DivideAmongTargetsDecision)
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, bears, PLUS_ONE), 4)


func test_with_no_targets_nothing_is_divided() -> void:
	var engine: MmEngine = _hero_main([_bears()], [], [Scenario.free_storm()])
	var bears: int = _hero_permanent(engine, "Bears")

	assert_eq(Scenario.cast_divided(engine, "Storm", [], []), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, bears, PLUS_ONE), 0)
	assert_eq(Scenario.events_of(engine, DivisionChosenEvent).size(), 0)


func test_a_target_gone_loses_its_share_and_the_others_keep_theirs() -> void:
	var engine: MmEngine = _hero_main([_bears(), _elves()], [], [Scenario.free_storm(), Scenario.free_destroy("Kill")])
	var bears: int = _hero_permanent(engine, "Bears")
	var elves: int = _hero_permanent(engine, "Elves")
	assert_eq(Scenario.cast_divided(engine, "Storm", [_ref(elves), _ref(bears)], [3, 1]), "")

	assert_eq(Scenario.cast(engine, _hand(engine, "Kill"), [_ref(elves)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, bears, PLUS_ONE), 1, "CR 608.2b: the Elves' three are not given to it.")


func test_x_is_the_greatest_power_among_your_creatures_and_the_damage_is_dealt_at_once() -> void:
	var engine: MmEngine = _hero_main([_bears(), Scenario.creature("Wurm", 6, 4)], [_giant(), _angel()], [Scenario.free_onslaught()])
	var giant: int = Scenario.permanent_named(engine, engine.villain().id, "Giant")
	var angel: int = Scenario.permanent_named(engine, engine.villain().id, "Angel")
	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, _hand(engine, "Onslaught"))), "")
	assert_eq(Scenario.choose_targets(engine, [_ref(giant), _ref(angel)]), "")

	var division: DivideAmongTargetsDecision = engine.pending_decision() as DivideAmongTargetsDecision
	assert_not_null(division)
	if division == null:
		return
	assert_eq(division.amount, 6, "The Wurm's power.")
	assert_true(division.is_damage)
	assert_eq(division.lethal_amounts, [3, 4] as Array[int])
	assert_eq(engine.submit([3, 3]), "")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.permanents_named(engine, engine.villain().id, "Giant").size(), 0)
	assert_eq(engine.game_state().object(angel).damage_marked, 3)
	var batches: Array[int] = []
	for event: MmEvent in Scenario.events_of(engine, DamageEvent):
		if not batches.has((event as DamageEvent).batch):
			batches.append((event as DamageEvent).batch)
	assert_eq(batches.size(), 1, "Dealt at once, as one batch (A144).")


func test_no_more_targets_can_be_chosen_than_there_is_to_divide() -> void:
	var engine: MmEngine = _hero_main([_bears()], [_giant(), _angel(), _elves()], [Scenario.free_onslaught()])

	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, _hand(engine, "Onslaught"))), "")

	var choice: ChooseTargetsDecision = engine.pending_decision() as ChooseTargetsDecision
	assert_not_null(choice)
	if choice == null:
		return
	assert_eq(choice.most, 2, "CR 601.2d: two damage can't give three targets one each.")


func test_x_is_fixed_as_the_spell_is_cast() -> void:
	var engine: MmEngine = _hero_main([_bears()], [_angel()], [Scenario.free_onslaught(), Scenario.pump_spell("Growth", 3, 3)])
	var bears: int = _hero_permanent(engine, "Bears")
	var angel: int = Scenario.permanent_named(engine, engine.villain().id, "Angel")
	assert_eq(Scenario.cast_divided(engine, "Onslaught", [_ref(angel)], []), "")

	assert_eq(Scenario.cast(engine, _hand(engine, "Growth"), [_ref(bears)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.game_state().object(angel).damage_marked, 2, "As you cast this spell, the Bears' power was 2.")


func test_with_no_creature_of_yours_it_is_cast_with_no_targets() -> void:
	var engine: MmEngine = _hero_main([], [_angel()], [Scenario.free_onslaught()])
	var angel: int = Scenario.permanent_named(engine, engine.villain().id, "Angel")

	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, _hand(engine, "Onslaught"))), "")
	var choice: ChooseTargetsDecision = engine.pending_decision() as ChooseTargetsDecision
	assert_not_null(choice)
	if choice == null:
		return
	assert_eq(choice.most, 0)
	assert_ne(Scenario.choose_targets(engine, [_ref(angel)]), "", "Nothing to give it.")
	assert_eq(Scenario.choose_targets(engine, []), "")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.game_state().object(angel).damage_marked, 0)


func test_the_division_is_kept_by_a_copy_and_a_replay_and_told_apart_by_the_fingerprint() -> void:
	var permanents: Array[MmCardDefinition] = [_bears(), _elves()]
	var no_cards: Array[MmCardDefinition] = []
	var held: Array[MmCardDefinition] = [Scenario.free_storm()]
	var setup: MmEncounterSetup = Scenario.combat_setup(permanents, no_cards, held)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, permanents, no_cards, held, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	var other: MmEngine = Scenario.permanents_ready_with(setup, permanents, no_cards, held, no_cards, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	if engine == null:
		return
	var bears: int = _hero_permanent(engine, "Bears")
	var elves: int = _hero_permanent(engine, "Elves")
	assert_eq(Scenario.cast_divided(engine, "Storm", [_ref(elves), _ref(bears)], [3, 1]), "")
	assert_eq(Scenario.cast_divided(other, "Storm", [_ref(elves), _ref(bears)], [1, 3]), "")

	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(5))
	var replayed: MmEngine = MmEngine.replay(setup, engine.decision_log())

	assert_ne(other.fingerprint(), engine.fingerprint())
	assert_eq(replayed.fingerprint(), engine.fingerprint())
	assert_eq(Scenario.resolve_stack(copy), "")
	assert_eq([Scenario.counters_on(copy, elves, PLUS_ONE), Scenario.counters_on(copy, bears, PLUS_ONE)], [3, 1])


func test_overloaded_counters_give_each_creature_the_whole_amount() -> void:
	# The user's ruling: overloaded, each thing it finds gets all of it, as though it were the
	# only target chosen (engine ADR 0115's addendum).
	var engine: MmEngine = _hero_main([_bears(), _elves()], [_giant()], [Scenario.overloaded(Scenario.free_storm())])
	var bears: int = _hero_permanent(engine, "Bears")
	var elves: int = _hero_permanent(engine, "Elves")
	var giant: int = Scenario.permanent_named(engine, engine.villain().id, "Giant")

	assert_eq(Scenario.cast(engine, _hand(engine, "Storm")), "", "Nothing is targeted or divided.")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq([Scenario.counters_on(engine, bears, PLUS_ONE), Scenario.counters_on(engine, elves, PLUS_ONE)], [4, 4])
	assert_eq(Scenario.counters_on(engine, giant, PLUS_ONE), 0, "Only creatures you control.")


func test_overloaded_damage_deals_x_to_each_creature_x_fixed_as_it_is_cast() -> void:
	var engine: MmEngine = _hero_main([_bears()], [_giant(), _angel()],
		[Scenario.overloaded(Scenario.free_onslaught()), Scenario.pump_spell("Growth", 3, 3)])
	var bears: int = _hero_permanent(engine, "Bears")
	var angel: int = Scenario.permanent_named(engine, engine.villain().id, "Angel")
	assert_eq(Scenario.cast(engine, _hand(engine, "Onslaught")), "")

	assert_eq(Scenario.cast(engine, _hand(engine, "Growth"), [_ref(bears)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.game_state().object(angel).damage_marked, 2, "The Bears' power as it was cast.")
	assert_eq(engine.game_state().object(bears).damage_marked, 2, "Each creature, its own too.")
	assert_eq(Scenario.permanents_named(engine, engine.villain().id, "Giant").size(), 1, "2 damage to a 3/3.")


# --- Players among the targets (CR 115.4, engine ADR 0115's third addendum) ----------------


func test_one_or_two_any_targets_offer_both_players_first_then_the_creatures() -> void:
	var engine: MmEngine = _hero_main([_bears()], [_giant()], [Scenario.free_forked_bolt()])
	var bears: int = _hero_permanent(engine, "Bears")
	var giant: int = Scenario.permanent_named(engine, engine.villain().id, "Giant")

	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, _hand(engine, "Forked Bolt"))), "")

	var choice: ChooseTargetsDecision = engine.pending_decision() as ChooseTargetsDecision
	assert_not_null(choice)
	if choice == null:
		return
	assert_eq([choice.least, choice.most], [1, 2])
	assert_eq(choice.candidates.size(), 4)
	assert_true(choice.candidates[0].equals(_player(engine.hero().id)), "Players first, in ID order.")
	assert_true(choice.candidates[1].equals(_player(engine.villain().id)))
	assert_true(choice.candidates.slice(2).any(func(candidate: MmReference) -> bool: return candidate.equals(_ref(bears))))
	assert_true(choice.candidates.slice(2).any(func(candidate: MmReference) -> bool: return candidate.equals(_ref(giant))))
	assert_ne(engine.submit([1, 1]), "", "CR 115.3: the same player can't be chosen twice.")


func test_a_creature_and_a_player_are_asked_a_division_and_each_is_dealt_its_share_at_once() -> void:
	var engine: MmEngine = _hero_main([], [_bears()], [Scenario.free_forked_bolt()])
	var bears: int = Scenario.permanent_named(engine, engine.villain().id, "Bears")
	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, _hand(engine, "Forked Bolt"))), "")
	assert_eq(Scenario.choose_targets(engine, [_ref(bears), _player(engine.villain().id)]), "")

	var division: DivideAmongTargetsDecision = engine.pending_decision() as DivideAmongTargetsDecision
	assert_not_null(division)
	if division == null:
		return
	assert_eq(division.amount, 2)
	assert_true(division.is_damage)
	assert_eq(division.lethal_amounts, [2, 20] as Array[int], "A player's is their life (CR 704.5a).")
	assert_ne(engine.submit([2, 0]), "", "CR 601.2d: each target gets at least one.")
	assert_eq(engine.submit([1, 1]), "")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.game_state().object(bears).damage_marked, 1)
	assert_eq(engine.villain().life, 19)
	var batches: Array[int] = []
	for event: MmEvent in Scenario.events_of(engine, DamageEvent):
		if not batches.has((event as DamageEvent).batch):
			batches.append((event as DamageEvent).batch)
	assert_eq(batches.size(), 1, "Dealt at once, as one batch.")


func test_a_lone_player_is_given_it_all_unasked_and_a_players_lethal_is_the_life_they_have() -> void:
	var engine: MmEngine = _hero_main([], [_bears()], [Scenario.free_forked_bolt(), Scenario.free_forked_bolt("Second Bolt")])
	var bears: int = Scenario.permanent_named(engine, engine.villain().id, "Bears")
	var villain: MmReference = _player(engine.villain().id)

	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, _hand(engine, "Forked Bolt"))), "")
	assert_eq(Scenario.choose_targets(engine, [villain]), "")
	assert_false(engine.pending_decision() is DivideAmongTargetsDecision)
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(engine.villain().life, 18)
	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, _hand(engine, "Second Bolt"))), "")
	assert_eq(Scenario.choose_targets(engine, [villain, _ref(bears)]), "")

	var division: DivideAmongTargetsDecision = engine.pending_decision() as DivideAmongTargetsDecision
	assert_not_null(division)
	if division == null:
		return
	assert_eq(division.lethal_amounts, [18, 2] as Array[int], "In the order chosen.")


func test_both_players_may_be_its_two_targets() -> void:
	var engine: MmEngine = _hero_main([_bears()], [], [Scenario.free_forked_bolt()])

	assert_eq(Scenario.cast_divided(engine, "Forked Bolt", [_player(engine.hero().id), _player(engine.villain().id)], [1, 1]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq([engine.hero().life, engine.villain().life], [19, 19])


func test_a_creature_gone_loses_its_share_and_the_player_keeps_theirs() -> void:
	var engine: MmEngine = _hero_main([], [_bears()], [Scenario.free_forked_bolt(), Scenario.free_bounce("Bounce")])
	var bears: int = Scenario.permanent_named(engine, engine.villain().id, "Bears")
	assert_eq(Scenario.cast_divided(engine, "Forked Bolt", [_ref(bears), _player(engine.villain().id)], [1, 1]), "")

	assert_eq(Scenario.cast(engine, _hand(engine, "Bounce"), [_ref(bears)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.villain().life, 19, "CR 608.2b: the Bears' one is not given to the Villain.")


func test_overloaded_it_deals_two_to_each_creature_and_each_player() -> void:
	# Engine ADR 0115's addendum: overloaded, each thing it finds gets all of it.
	var engine: MmEngine = _hero_main([_spider()], [_bears()], [Scenario.overloaded(Scenario.free_forked_bolt())])
	var spider: int = _hero_permanent(engine, "Spider")

	assert_eq(Scenario.cast(engine, _hand(engine, "Forked Bolt")), "", "Nothing is targeted or divided.")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq([engine.hero().life, engine.villain().life], [18, 18])
	assert_eq(engine.game_state().object(spider).damage_marked, 2, "Its own creature too.")
	assert_eq(Scenario.permanents_named(engine, engine.villain().id, "Bears").size(), 0)


# --- A triggered ability divides as it is put on the stack (CR 603.3d) ---------------------


func test_a_trigger_with_two_targets_is_asked_a_division_as_it_goes_on_the_stack() -> void:
	var engine: MmEngine = _hero_main([_caller(), _bears(), _elves()], [], [_grow(3), _kill()])
	var bears: int = _hero_permanent(engine, "Bears")
	var elves: int = _hero_permanent(engine, "Elves")
	assert_eq(_kill_caller(engine), "")
	assert_eq(Scenario.choose_targets(engine, [_ref(elves), _ref(bears)]), "")

	var division: DivideAmongTargetsDecision = engine.pending_decision() as DivideAmongTargetsDecision
	assert_not_null(division)
	if division == null:
		return
	assert_eq(division.amount, 3)
	assert_eq(division.player_id, engine.hero().id)
	assert_false(division.is_damage)
	assert_eq(division.counter_kind, PLUS_ONE)
	assert_ne(engine.submit([3, 0]), "", "CR 601.2d: each target gets at least one.")
	assert_eq(engine.submit([2, 1]), "")
	assert_eq(engine.game_state().stack.size(), 1, "Divided as it was put on the stack, before it resolves.")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq([Scenario.counters_on(engine, elves, PLUS_ONE), Scenario.counters_on(engine, bears, PLUS_ONE)], [2, 1])


func test_x_is_read_from_the_creature_as_it_last_existed() -> void:
	var engine: MmEngine = _hero_main([_caller(), _bears(), _elves()], [], [_grow(3), _kill()])
	var bears: int = _hero_permanent(engine, "Bears")
	assert_eq(_kill_caller(engine), "")

	var card: int = Scenario.card_in_graveyard(engine, engine.hero(), "Caller")
	assert_eq(engine.game_state().object(card).counters_of(PLUS_ONE), 0, "The card in the graveyard has none.")
	assert_eq(Scenario.choose_targets(engine, [_ref(bears)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, bears, PLUS_ONE), 3, "The three it had as it died.")


func test_one_target_of_a_trigger_is_given_it_all_unasked() -> void:
	var engine: MmEngine = _hero_main([_caller(), _bears(), _elves()], [], [_grow(3), _kill()])
	var bears: int = _hero_permanent(engine, "Bears")
	assert_eq(_kill_caller(engine), "")

	assert_eq(Scenario.choose_targets(engine, [_ref(bears)]), "")
	assert_false(engine.pending_decision() is DivideAmongTargetsDecision)
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, bears, PLUS_ONE), 3)


func test_with_x_0_a_trigger_asks_nothing_and_still_goes_on_the_stack() -> void:
	var engine: MmEngine = _hero_main([_caller(), _bears()], [], [_kill()])
	var bears: int = _hero_permanent(engine, "Bears")

	assert_eq(_kill_caller(engine), "")

	assert_true(engine.game_state().stack.is_empty(), "No choice of targets was asked: it resolved.")
	assert_eq(Scenario.events_of(engine, TriggeredAbilityPutOnStackEvent).size(), 1)
	assert_eq(Scenario.events_of(engine, TriggerRemovedEvent).size(), 0)
	assert_eq(Scenario.events_of(engine, DivisionChosenEvent).size(), 0)
	assert_eq(Scenario.counters_on(engine, bears, PLUS_ONE), 0)


func test_with_no_creature_of_yours_a_trigger_asks_nothing_and_is_not_removed() -> void:
	var engine: MmEngine = _hero_main([_caller()], [_giant()], [_grow(3), _kill()])
	var giant: int = Scenario.permanent_named(engine, engine.villain().id, "Giant")

	assert_eq(_kill_caller(engine), "")

	assert_true(engine.game_state().stack.is_empty(), "Nothing was asked: it resolved.")
	assert_eq(Scenario.events_of(engine, TriggeredAbilityPutOnStackEvent).size(), 1)
	assert_eq(Scenario.events_of(engine, TriggerRemovedEvent).size(), 0, "\"Any number\" may be none (CR 603.3d).")
	assert_eq(Scenario.counters_on(engine, giant, PLUS_ONE), 0, "Only creatures you control.")


func test_a_trigger_can_choose_no_more_targets_than_there_is_to_divide() -> void:
	var engine: MmEngine = _hero_main([_caller(), _bears(), _elves(), _spider()], [], [_grow(2), _kill()])

	assert_eq(_kill_caller(engine), "")

	var choice: ChooseTargetsDecision = engine.pending_decision() as ChooseTargetsDecision
	assert_not_null(choice)
	if choice == null:
		return
	assert_eq(choice.candidates.size(), 3)
	assert_eq(choice.most, 2, "CR 601.2d: two counters can't give three targets one each.")


func test_a_target_of_a_trigger_gone_loses_its_share() -> void:
	var engine: MmEngine = _hero_main([_caller(), _bears(), _elves()], [], [_grow(3), _kill(), Scenario.free_destroy("Slay")])
	var bears: int = _hero_permanent(engine, "Bears")
	var elves: int = _hero_permanent(engine, "Elves")
	assert_eq(_kill_caller(engine), "")
	assert_eq(Scenario.choose_targets(engine, [_ref(elves), _ref(bears)]), "")
	assert_eq(Scenario.divide(engine, [2, 1]), "")

	assert_eq(Scenario.cast(engine, _hand(engine, "Slay"), [_ref(elves)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, bears, PLUS_ONE), 1, "CR 608.2b: the Elves' two are not given to it.")


func test_a_copy_taken_while_a_trigger_divides_still_asks_it_and_divides_the_same() -> void:
	var engine: MmEngine = _hero_main([_caller(), _bears(), _elves()], [], [_grow(3), _kill()])
	var bears: int = _hero_permanent(engine, "Bears")
	var elves: int = _hero_permanent(engine, "Elves")
	assert_eq(_kill_caller(engine), "")
	assert_eq(Scenario.choose_targets(engine, [_ref(elves), _ref(bears)]), "")

	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(5))

	var division: DivideAmongTargetsDecision = copy.pending_decision() as DivideAmongTargetsDecision
	assert_not_null(division)
	if division == null:
		return
	assert_eq(division.amount, 3)
	assert_eq(Scenario.divide(copy, [1, 2]), "")
	assert_eq(Scenario.resolve_stack(copy), "")
	assert_eq([Scenario.counters_on(copy, elves, PLUS_ONE), Scenario.counters_on(copy, bears, PLUS_ONE)], [1, 2])
	assert_true(engine.pending_decision() is DivideAmongTargetsDecision, "The original is still asked.")

func _ref(object_id: int) -> MmReference:
	return MmReference.to_object(object_id)


func _player(player_id: int) -> MmReference:
	return MmReference.to_player(player_id)


func _hero_main(hero_permanents: Array[MmCardDefinition], villain_permanents: Array[MmCardDefinition],
		hand: Array[MmCardDefinition]) -> MmEngine:
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hand, villain_permanents)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine


func _bears() -> MmCardDefinition:
	return Scenario.creature("Bears", 2, 2)


func _elves() -> MmCardDefinition:
	return Scenario.creature("Elves", 1, 1)


func _spider() -> MmCardDefinition:
	return Scenario.creature("Spider", 2, 4)


func _giant() -> MmCardDefinition:
	return Scenario.creature("Giant", 3, 3)


func _angel() -> MmCardDefinition:
	return Scenario.creature("Angel", 4, 4)


func _hand(engine: MmEngine, card_name: String) -> int:
	return Scenario.card_in_hand(engine, engine.hero(), card_name)


func _hero_permanent(engine: MmEngine, card_name: String) -> int:
	return Scenario.permanent_named(engine, engine.hero().id, card_name)


## A 2/2 after Quirion Beastcaller's dies trigger: "When this creature dies, distribute X
## +1/+1 counters among any number of target creatures you control, where X is the number of
## +1/+1 counters on this creature."
func _caller() -> MmCardDefinition:
	var itself: SourceSelection = SourceSelection.new()
	itself.is_as_it_last_existed = true
	return Scenario.creature("Caller", 2, 2, [Scenario.triggered(Scenario.dies(IsSourceFilter.new()),
		[Scenario.divided_counters(PLUS_ONE, Scenario.targeted(0))],
		[Scenario.divided(Scenario.any_number_of_targets(Scenario.creature_you_control()), Scenario.counters_of(PLUS_ONE, itself))])])


## An instant costing {0}: "Put [param amount] +1/+1 counters on target creature."
func _grow(amount: int) -> MmCardDefinition:
	return Scenario.free_counters("Grow", PLUS_ONE, amount)


func _kill() -> MmCardDefinition:
	return Scenario.free_destroy("Kill")


## Grows the Hero's Caller when Grow is in hand, then kills it and passes until its dies
## trigger asks the Hero something, or the stack is empty again.
func _kill_caller(engine: MmEngine) -> String:
	var caller: int = _hero_permanent(engine, "Caller")
	if Scenario.card_in_hand(engine, engine.hero(), "Grow") != -1:
		var error: String = Scenario.cast(engine, _hand(engine, "Grow"), [_ref(caller)])
		if error == "":
			error = Scenario.resolve_stack(engine)
		if error != "":
			return error
	var killed: String = Scenario.cast(engine, _hand(engine, "Kill"), [_ref(caller)])
	if killed != "":
		return killed
	return Scenario.autoplay(engine, func(running: MmEngine) -> bool:
		var asked: MmPendingDecision = running.pending_decision()
		return asked is ChooseTargetsDecision or asked is DivideAmongTargetsDecision \
			or (running.game_state().stack.is_empty() and asked is PriorityDecision and running.game_state().pending_triggers.is_empty()))
