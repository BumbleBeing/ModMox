extends GutTest
## "Put its counters on [recipients]" (CR 122.8, engine ADR 0096's second addendum), as
## Dockworker Drone's "When this creature dies, put its counters on target creature you
## control.": as many counters of each kind as the creature had as it last existed (CR 608.2h)
## are put on the target, all at once (CR 122.6), and none is moved. Drone is a 1/1 costing
## {0} with Dockworker Drone's two abilities, entering with one +1/+1 counter unless another
## number is given; Bear a 2/2 costing {0}.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const PLUS := MmCounter.Kind.PLUS_ONE_PLUS_ONE
const MINUS := MmCounter.Kind.MINUS_ONE_MINUS_ONE
const STUN := MmCounter.Kind.STUN


func test_every_kind_of_counter_it_had_is_put_on_the_target_at_once() -> void:
	var held: Array[MmCardDefinition] = [Scenario.free_impede("Impede", 2), Scenario.free_destroy("Murder")]
	var engine: MmEngine = _hero_main([Scenario.drone(), _bear()], held)
	var drone: int = Scenario.permanent_named(engine, engine.hero().id, "Drone")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	assert_eq(Scenario.cast_and_resolve(engine, "Impede", [_object(drone)]), "")
	_kill(engine, "Murder", drone)

	assert_eq(Scenario.choose_target(engine, _object(bear)), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, bear, PLUS), 1)
	assert_eq(Scenario.counters_on(engine, bear, STUN), 2)
	assert_eq(Scenario.pt(engine, bear), [3, 3])
	var put: Array[CountersPutEvent] = _put_on(engine, bear)
	assert_eq(_kinds_and_amounts(put), [[PLUS, 1], [STUN, 2]], "One event for each kind.")
	if not put.is_empty():
		assert_eq(put[0].batch, put[-1].batch, "CR 122.6: all at once.")
		assert_eq(put[0].putting_player_id, engine.hero().id, "Put by the ability's controller.")
	assert_eq(Scenario.events_of(engine, CountersRemovedEvent).size(), 0, "CR 122.8: put, not moved.")


func test_with_no_counters_it_still_targets_and_resolves_and_puts_nothing() -> void:
	var engine: MmEngine = _hero_main([Scenario.drone("Drone", 0), Scenario.counter_watcher("Watcher")],
		[Scenario.free_destroy("Murder")])
	var watcher: int = Scenario.permanent_named(engine, engine.hero().id, "Watcher")
	_kill(engine, "Murder", Scenario.permanent_named(engine, engine.hero().id, "Drone"))

	assert_eq(Scenario.choose_target(engine, _object(watcher)), "")
	var trigger: int = Scenario.stack_ids(engine)[0]
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_true(Scenario.left_stack(engine, trigger).did_resolve, "It has no \"if\": it triggers, targets and resolves.")
	assert_eq(_put_on(engine, watcher).size(), 0)
	assert_eq(Scenario.triggers_of(engine, "Watcher"), 0)


func test_its_counters_are_read_as_it_last_existed_even_once_its_card_has_left_the_graveyard() -> void:
	# CR 608.2h: the counters were on the permanent, never on the card it became.
	var held: Array[MmCardDefinition] = [Scenario.free_destroy("Murder"), Scenario.free_bury()]
	var engine: MmEngine = _hero_main([Scenario.drone("Drone", 2), _bear()], held)
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	_kill(engine, "Murder", Scenario.permanent_named(engine, engine.hero().id, "Drone"))
	assert_eq(Scenario.choose_target(engine, _object(bear)), "")

	var dead: int = Scenario.card_in_graveyard(engine, engine.hero(), "Drone")
	assert_eq(engine.game_state().object(dead).counters_of(PLUS), 0, "ADR 0008: a new object, with none.")
	assert_eq(Scenario.cast_and_resolve(engine, "Bury", [_object(dead)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.card_in_exile(engine, engine.hero(), "Drone"), -1)
	assert_eq(Scenario.counters_on(engine, bear, PLUS), 2)


func test_left_with_no_toughness_it_puts_both_kinds_and_they_cancel_on_the_target() -> void:
	# CR 704.3: it dies in the same check that would cancel its counters (CR 704.5f, 704.5q),
	# so it had its +1/+1 counter and two -1/-1 counters as it last existed. On the target,
	# the next check cancels one of each (CR 704.5q).
	var engine: MmEngine = _hero_main([Scenario.drone(), Scenario.creature("Giant", 3, 3)],
		[Scenario.free_counters("Wither", MINUS, 2)])
	var giant: int = Scenario.permanent_named(engine, engine.hero().id, "Giant")
	_kill(engine, "Wither", Scenario.permanent_named(engine, engine.hero().id, "Drone"))

	assert_eq(Scenario.choose_target(engine, _object(giant)), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(_kinds_and_amounts(_put_on(engine, giant)), [[PLUS, 1], [MINUS, 2]])
	assert_eq(Scenario.counters_on(engine, giant, PLUS), 0)
	assert_eq(Scenario.counters_on(engine, giant, MINUS), 1)
	assert_eq(Scenario.pt(engine, giant), [2, 2])


func test_a_plus_one_counter_put_on_a_creature_with_a_minus_one_counter_is_put_then_cancels() -> void:
	# CR 704.5q: the counter is put, so "whenever +1/+1 counters are put" triggers, and then
	# the two cancel.
	var held: Array[MmCardDefinition] = [Scenario.free_counters("Wither", MINUS, 1), Scenario.free_destroy("Murder")]
	var engine: MmEngine = _hero_main([Scenario.drone(), Scenario.counter_watcher("Watcher")], held)
	var watcher: int = Scenario.permanent_named(engine, engine.hero().id, "Watcher")
	assert_eq(Scenario.cast_and_resolve(engine, "Wither", [_object(watcher)]), "")
	assert_eq(Scenario.pt(engine, watcher), [1, 1])
	_kill(engine, "Murder", Scenario.permanent_named(engine, engine.hero().id, "Drone"))

	assert_eq(Scenario.choose_target(engine, _object(watcher)), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, watcher, PLUS), 0)
	assert_eq(Scenario.counters_on(engine, watcher, MINUS), 0)
	assert_eq(Scenario.pt(engine, watcher), [2, 2])
	assert_eq(Scenario.triggers_of(engine, "Watcher"), 1)


func test_a_target_gone_before_it_resolves_gets_nothing() -> void:
	# CR 608.2b.
	var held: Array[MmCardDefinition] = [Scenario.free_destroy("Murder"), Scenario.free_destroy("Slay")]
	var engine: MmEngine = _hero_main([Scenario.drone(), _bear()], held)
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	_kill(engine, "Murder", Scenario.permanent_named(engine, engine.hero().id, "Drone"))
	assert_eq(Scenario.choose_target(engine, _object(bear)), "")
	var trigger: int = Scenario.stack_ids(engine)[0]
	var put_before: int = Scenario.events_of(engine, CountersPutEvent).size()

	assert_eq(Scenario.cast_and_resolve(engine, "Slay", [_object(bear)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_false(Scenario.left_stack(engine, trigger).did_resolve)
	assert_eq(Scenario.events_of(engine, CountersPutEvent).size(), put_before, "Nothing was put anywhere.")


func test_it_is_saved_with_its_card() -> void:
	var path: String = "user://test_putting_its_counters.tres"
	assert_eq(ResourceSaver.save(Scenario.drone(), path), OK)

	var loaded: MmCardDefinition = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as MmCardDefinition

	var dies: TriggeredAbility = loaded.abilities[1] as TriggeredAbility
	var put: PutItsCountersEffect = dies.effects[0] as PutItsCountersEffect
	assert_not_null(put)
	assert_true(put.selection is TriggeringObjectSelection and put.recipients is TargetSelection, "Saved as made.")
	DirAccess.remove_absolute(path)


## Casts the Hero's [param spell_name] at [param object_id] and lets it resolve, which kills a
## Drone, whose trigger then asks for its target.
func _kill(engine: MmEngine, spell_name: String, object_id: int) -> void:
	assert_eq(Scenario.cast_and_resolve(engine, spell_name, [_object(object_id)]), "")
	assert_true(engine.pending_decision() is ChooseTargetDecision, "Its trigger asks for a target.")


## The counters put on [param object_id], in the order they were put.
func _put_on(engine: MmEngine, object_id: int) -> Array[CountersPutEvent]:
	var found: Array[CountersPutEvent] = []
	for event: MmEvent in Scenario.events_of(engine, CountersPutEvent):
		var put: CountersPutEvent = event as CountersPutEvent
		if put.object_id == object_id:
			found.append(put)
	return found


## Each of [param put] as its kind and amount.
func _kinds_and_amounts(put: Array[CountersPutEvent]) -> Array:
	var pairs: Array = []
	for event: CountersPutEvent in put:
		pairs.append([event.kind, event.amount])
	return pairs


func _object(id: int) -> MmReference:
	return MmReference.to_object(id)


func _bear() -> MmCardDefinition:
	return Scenario.creature("Bear", 2, 2)


## The Hero in their main phase of Game Turn 3, having cast [param hero_permanents] on Game
## Turn 1, and holding [param hero_extras].
func _hero_main(hero_permanents: Array[MmCardDefinition], hero_extras: Array[MmCardDefinition]) -> MmEngine:
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hero_extras)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
