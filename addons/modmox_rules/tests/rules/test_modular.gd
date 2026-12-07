extends GutTest
## The keyword modular (CR 702.43a): "Modular N" means "This permanent enters with N +1/+1
## counters on it" and "When this permanent is put into a graveyard from the battlefield, you
## may put a +1/+1 counter on target artifact creature for each +1/+1 counter on this
## permanent." The counters are counted on it as it last existed (CR 608.2h, engine ADR
## 0125). Arcbound is a 0/0 artifact creature costing {0} with modular 1 unless another
## number is given; Golem a 2/2 artifact creature costing {0}; Shock an instant costing {0}
## that deals damage to any target.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const PLUS_ONE := MmCounter.Kind.PLUS_ONE_PLUS_ONE
const MINUS_ONE := MmCounter.Kind.MINUS_ONE_MINUS_ONE
const YES := ChooseYesOrNoDecision.Choice.YES
const NO := ChooseYesOrNoDecision.Choice.NO
const NO_CARDS: Array[MmCardDefinition] = []


func test_a_zero_zero_enters_with_its_counters_and_lives() -> void:
	var engine: MmEngine = _hero_main([Scenario.arcbound("Arcbound", 2)], NO_CARDS)

	var arcbound: int = Scenario.permanent_named(engine, engine.hero().id, "Arcbound")
	assert_ne(arcbound, -1, "CR 614.1c: it was never a 0/0 on the battlefield.")
	assert_eq(Scenario.counters_on(engine, arcbound, PLUS_ONE), 2)
	assert_eq(Scenario.pt(engine, arcbound), [2, 2])
	assert_eq(Scenario.triggers_of(engine, "Arcbound"), 0)


func test_yes_puts_a_counter_on_target_artifact_creature_for_each_counter_it_had() -> void:
	var held: Array[MmCardDefinition] = [Scenario.free_counters("Grow", PLUS_ONE, 2), Scenario.free_shock("Shock", 3)]
	var engine: MmEngine = _hero_main([Scenario.arcbound(), Scenario.golem()], held)
	var arcbound: int = Scenario.permanent_named(engine, engine.hero().id, "Arcbound")
	var golem: int = Scenario.permanent_named(engine, engine.hero().id, "Golem")
	assert_eq(Scenario.cast_and_resolve(engine, "Grow", [_object(arcbound)]), "")
	_kill(engine, "Shock", arcbound)

	assert_eq(Scenario.choose_target(engine, _object(golem)), "")
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")
	assert_eq(engine.submit(YES), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, golem, PLUS_ONE), 3, "Its own counter and the two put on it.")
	assert_eq(Scenario.pt(engine, golem), [5, 5])
	var dead: int = Scenario.card_in_graveyard(engine, engine.hero(), "Arcbound")
	assert_eq(engine.game_state().object(dead).counters_of(PLUS_ONE), 0, "ADR 0008: a new object, with none.")


func test_no_puts_none() -> void:
	var engine: MmEngine = _hero_main([Scenario.arcbound(), Scenario.golem()], [Scenario.free_shock("Shock", 1)])
	var golem: int = Scenario.permanent_named(engine, engine.hero().id, "Golem")
	_kill(engine, "Shock", Scenario.permanent_named(engine, engine.hero().id, "Arcbound"))

	assert_eq(Scenario.choose_target(engine, _object(golem)), "")
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")
	assert_eq(engine.submit(NO), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, golem, PLUS_ONE), 0)


func test_its_counters_are_counted_even_once_its_card_has_left_the_graveyard() -> void:
	# CR 608.2h: what it was as it last existed on the battlefield, not the card it became.
	var held: Array[MmCardDefinition] = [Scenario.free_shock("Shock", 2), Scenario.free_bury()]
	var engine: MmEngine = _hero_main([Scenario.arcbound("Arcbound", 2), Scenario.golem()], held)
	var golem: int = Scenario.permanent_named(engine, engine.hero().id, "Golem")
	_kill(engine, "Shock", Scenario.permanent_named(engine, engine.hero().id, "Arcbound"))
	assert_eq(Scenario.choose_target(engine, _object(golem)), "")

	var dead: int = Scenario.card_in_graveyard(engine, engine.hero(), "Arcbound")
	assert_eq(Scenario.cast_and_resolve(engine, "Bury", [_object(dead)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.card_in_exile(engine, engine.hero(), "Arcbound"), -1)
	assert_eq(Scenario.counters_on(engine, golem, PLUS_ONE), 2, "Autoplay said yes.")


func test_it_may_target_an_opponents_artifact_creature() -> void:
	var engine: MmEngine = _hero_main([Scenario.arcbound()], [Scenario.free_shock("Shock", 1)], [Scenario.golem()])
	var theirs: int = Scenario.permanent_named(engine, engine.villain().id, "Golem")
	_kill(engine, "Shock", Scenario.permanent_named(engine, engine.hero().id, "Arcbound"))

	assert_eq(Scenario.choose_target(engine, _object(theirs)), "")
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")
	assert_eq(engine.submit(YES), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, theirs, PLUS_ONE), 1)


func test_only_artifact_creatures_of_either_player_are_offered() -> void:
	var mine: Array[MmCardDefinition] = [Scenario.arcbound(), Scenario.golem(), Scenario.creature("Bear", 2, 2),
		Scenario.artifact("Trinket", [])]
	var engine: MmEngine = _hero_main(mine, [Scenario.free_shock("Shock", 1)], [Scenario.golem()])
	var golems: Array[MmReference] = [_object(Scenario.permanent_named(engine, engine.hero().id, "Golem")),
		_object(Scenario.permanent_named(engine, engine.villain().id, "Golem"))]

	_kill(engine, "Shock", Scenario.permanent_named(engine, engine.hero().id, "Arcbound"))

	var offered: Array[MmReference] = (engine.pending_decision() as ChooseTargetDecision).candidates
	assert_eq(offered.size(), 2)
	for index: int in offered.size():
		assert_true(offered[index].equals(golems[index]), "Neither the Bear nor the Trinket is an artifact creature.")


func test_with_no_artifact_creature_to_target_it_is_removed() -> void:
	# CR 603.3d.
	var held: Array[MmCardDefinition] = [Scenario.free_shock("Shock", 1)]
	var engine: MmEngine = _hero_main([Scenario.arcbound(), Scenario.creature("Bear", 2, 2)], held)
	var arcbound: int = Scenario.permanent_named(engine, engine.hero().id, "Arcbound")

	assert_eq(Scenario.cast_and_resolve(engine, "Shock", [_object(arcbound)]), "")

	assert_eq(Scenario.triggers_of(engine, "Arcbound"), 1)
	assert_eq(Scenario.events_of(engine, TriggerRemovedEvent).size(), 1)
	assert_true(engine.game_state().stack.is_empty())


func test_an_artifact_creature_that_dies_with_it_cant_be_targeted() -> void:
	var quake: MmCardDefinition = Scenario.instant("Quake", Scenario.mana_cost(0), [],
		[Scenario.deal_damage(2, Scenario.each_creature())])
	var mine: Array[MmCardDefinition] = [Scenario.arcbound("Arcbound", 2), Scenario.golem(),
		Scenario.golem("Colossus", 3, 3)]
	var engine: MmEngine = _hero_main(mine, [quake])
	var colossus: int = Scenario.permanent_named(engine, engine.hero().id, "Colossus")

	assert_eq(Scenario.cast_and_resolve(engine, "Quake"), "")

	assert_eq(Scenario.permanent_named(engine, engine.hero().id, "Golem"), -1, "It died with the Arcbound.")
	var offered: Array[MmReference] = (engine.pending_decision() as ChooseTargetDecision).candidates
	assert_eq(offered.size(), 1)
	assert_true(offered[0].equals(_object(colossus)))


func test_a_target_gone_before_it_resolves_gets_nothing_and_nothing_is_asked() -> void:
	# CR 608.2b.
	var held: Array[MmCardDefinition] = [Scenario.free_shock("Shock", 1), Scenario.free_shock("Bolt", 2)]
	var engine: MmEngine = _hero_main([Scenario.arcbound(), Scenario.golem()], held)
	var golem: int = Scenario.permanent_named(engine, engine.hero().id, "Golem")
	_kill(engine, "Shock", Scenario.permanent_named(engine, engine.hero().id, "Arcbound"))
	assert_eq(Scenario.choose_target(engine, _object(golem)), "")
	var trigger: int = Scenario.stack_ids(engine)[0]

	assert_eq(Scenario.cast_and_resolve(engine, "Bolt", [_object(golem)]), "")
	var asked: Array[bool] = [false]
	assert_eq(Scenario.autoplay(engine, func(running: MmEngine) -> bool:
		asked[0] = asked[0] or running.pending_decision() is ChooseYesOrNoDecision
		return running.game_state().stack.is_empty() and running.pending_decision() is PriorityDecision), "")

	assert_false(asked[0])
	assert_false(Scenario.left_stack(engine, trigger).did_resolve)


func test_exiled_instead_of_dying_it_doesnt_trigger() -> void:
	# CR 702.43a: "put into a graveyard from the battlefield".
	var held: Array[MmCardDefinition] = [Scenario.free_malfunction("Malfunction", 1)]
	var engine: MmEngine = _hero_main([Scenario.arcbound(), Scenario.golem()], held)

	assert_eq(Scenario.cast_and_resolve(engine, "Malfunction"), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.card_in_exile(engine, engine.hero(), "Arcbound"), -1)
	assert_eq(Scenario.triggers_of(engine, "Arcbound"), 0)


func test_left_with_no_toughness_by_a_minus_one_counter_it_still_counts_its_plus_one_counter() -> void:
	# CR 704.3: it dies in the same check that would cancel its counters (CR 704.5f, 704.5q),
	# so it dies with its +1/+1 counter on it.
	var held: Array[MmCardDefinition] = [Scenario.free_counters("Wither", MINUS_ONE, 1)]
	var engine: MmEngine = _hero_main([Scenario.arcbound(), Scenario.golem()], held)
	var golem: int = Scenario.permanent_named(engine, engine.hero().id, "Golem")

	assert_eq(Scenario.cast_and_resolve(engine, "Wither", [_object(Scenario.permanent_named(engine, engine.hero().id,
		"Arcbound"))]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.permanent_named(engine, engine.hero().id, "Arcbound"), -1)
	assert_eq(Scenario.counters_on(engine, golem, PLUS_ONE), 1, "Autoplay targeted the Golem and said yes.")


func test_each_instance_works_on_its_own() -> void:
	# CR 702.43b: it enters with a counter from each, and each trigger counts them all.
	var twice: MmCardDefinition = Scenario.arcbound("Arcbound", 1, [Scenario.modular(1)])
	var engine: MmEngine = _hero_main([twice, Scenario.golem()], [Scenario.free_shock("Shock", 2)])
	var arcbound: int = Scenario.permanent_named(engine, engine.hero().id, "Arcbound")
	var golem: int = Scenario.permanent_named(engine, engine.hero().id, "Golem")
	assert_eq(Scenario.counters_on(engine, arcbound, PLUS_ONE), 2)

	assert_eq(Scenario.cast_and_resolve(engine, "Shock", [_object(arcbound)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.triggers_of(engine, "Arcbound"), 2)
	assert_eq(Scenario.counters_on(engine, golem, PLUS_ONE), 4, "Autoplay said yes to each.")


func test_copies_and_replays_answer_it_the_same_way() -> void:
	var mine: Array[MmCardDefinition] = [Scenario.arcbound(), Scenario.golem()]
	var held: Array[MmCardDefinition] = [Scenario.free_shock("Shock", 1)]
	var setup: MmEncounterSetup = Scenario.combat_setup(mine, NO_CARDS, held)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, mine, NO_CARDS, held, NO_CARDS, 3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine)
	_kill(engine, "Shock", Scenario.permanent_named(engine, engine.hero().id, "Arcbound"))
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")
	assert_eq(engine.submit(NO), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var replayed: MmEngine = MmEngine.replay(setup, engine.decision_log())

	assert_eq(replayed.fingerprint(), engine.fingerprint())
	assert_eq(Scenario.counters_on(replayed, Scenario.permanent_named(replayed, replayed.hero().id, "Golem"), PLUS_ONE), 0)


func test_it_is_saved_with_its_card() -> void:
	var path: String = "user://test_modular.tres"
	assert_eq(ResourceSaver.save(Scenario.arcbound("Arcbound", 3), path), OK)

	var loaded: MmCardDefinition = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as MmCardDefinition

	var modular: ModularAbility = loaded.abilities[0] as ModularAbility
	assert_not_null(modular)
	assert_eq(modular.count, 3)
	assert_eq(modular.targets.size(), 1)
	var put: PutCountersEffect = (modular.effects[0] as MayEffect).effect as PutCountersEffect
	assert_true(put.amount is CounterCountValue and put.recipients is TargetSelection, "Its effect was saved as made.")
	DirAccess.remove_absolute(path)


## Casts the Hero's [param shock_name] at [param object_id] and lets it resolve, which kills
## an Arcbound, whose trigger then asks for its target.
func _kill(engine: MmEngine, shock_name: String, object_id: int) -> void:
	assert_eq(Scenario.cast_and_resolve(engine, shock_name, [_object(object_id)]), "")
	assert_true(engine.pending_decision() is ChooseTargetDecision, "Its trigger asks for a target.")


func _object(id: int) -> MmReference:
	return MmReference.to_object(id)


## The Hero in their main phase of Game Turn 3, having cast [param hero_permanents] on Game
## Turn 1, with the Villain's [param villain_permanents] cast on Game Turn 2, and holding
## [param hero_extras].
func _hero_main(hero_permanents: Array[MmCardDefinition], hero_extras: Array[MmCardDefinition],
		villain_permanents: Array[MmCardDefinition] = []) -> MmEngine:
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hero_extras, villain_permanents)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
