extends GutTest
## "Move [amount] [kind] counters from [selection] onto [recipients]" (CR 122.5, engine ADR
## 0096's third addendum), as Explorer's Cache's "{T}: Move a +1/+1 counter from this artifact
## onto target creature. Activate only as a sorcery.": the counters are removed from the first
## permanent and put on the second, both at once. Nothing moves if either has left the
## battlefield, and no more move than the first has; its cost is only {T}, so it may be
## activated with none. Cache is an artifact costing {0} with Explorer's Cache's first and last
## abilities, entering with two +1/+1 counters unless another number is given; Bear a 2/2
## costing {0}, and Watcher a 2/2 gaining 1 life whenever +1/+1 counters are put on it.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const PLUS := MmCounter.Kind.PLUS_ONE_PLUS_ONE
const MINUS := MmCounter.Kind.MINUS_ONE_MINUS_ONE


func test_a_counter_is_removed_from_the_artifact_and_put_on_the_target_at_once() -> void:
	var engine: MmEngine = _hero_main([Scenario.cache(), Scenario.counter_watcher("Watcher")], [])
	var cache: int = Scenario.permanent_named(engine, engine.hero().id, "Cache")
	var watcher: int = Scenario.permanent_named(engine, engine.hero().id, "Watcher")

	assert_eq(Scenario.activate(engine, cache, [_object(watcher)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, cache, PLUS), 1)
	assert_eq(Scenario.counters_on(engine, watcher, PLUS), 1)
	assert_eq(Scenario.pt(engine, watcher), [3, 3])
	assert_eq(Scenario.triggers_of(engine, "Watcher"), 1, "CR 122.5: the counter is put, so \"put\" triggers.")
	var removed: Array[MmEvent] = Scenario.events_of(engine, CountersRemovedEvent)
	var put: Array[CountersPutEvent] = _put_on(engine, watcher)
	assert_eq(removed.size(), 1)
	assert_eq(put.size(), 1)
	if removed.size() == 1 and put.size() == 1:
		assert_eq((removed[0] as CountersRemovedEvent).object_id, cache)
		assert_eq(removed[0].batch, put[0].batch, "Removed and put at once.")
		assert_eq(put[0].putting_player_id, engine.hero().id, "Put by the ability's controller.")


func test_with_no_counter_it_may_still_be_activated_and_resolves_moving_nothing() -> void:
	var engine: MmEngine = _hero_main([Scenario.cache("Cache", 0), Scenario.counter_watcher("Watcher")], [])
	var cache: int = Scenario.permanent_named(engine, engine.hero().id, "Cache")
	var watcher: int = Scenario.permanent_named(engine, engine.hero().id, "Watcher")

	assert_eq(Scenario.activate(engine, cache, [_object(watcher)]), "", "Its cost is only {T}.")
	var ability: int = Scenario.stack_ids(engine)[0]
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_true(Scenario.left_stack(engine, ability).did_resolve)
	assert_eq(Scenario.events_of(engine, CountersRemovedEvent).size(), 0)
	assert_eq(_put_on(engine, watcher).size(), 0)
	assert_eq(Scenario.triggers_of(engine, "Watcher"), 0)


func test_an_artifact_gone_before_it_resolves_moves_nothing() -> void:
	# CR 122.5: the first permanent is no longer on the battlefield.
	var engine: MmEngine = _hero_main([Scenario.cache(), _bear()], [Scenario.free_shatter()])
	var cache: int = Scenario.permanent_named(engine, engine.hero().id, "Cache")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	assert_eq(Scenario.activate(engine, cache, [_object(bear)]), "")
	var ability: int = Scenario.stack_ids(engine)[0]

	assert_eq(Scenario.cast_and_resolve(engine, "Shatter", [_object(cache)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_true(Scenario.left_stack(engine, ability).did_resolve, "Its target is still legal.")
	assert_eq(Scenario.counters_on(engine, bear, PLUS), 0)
	assert_eq(_put_on(engine, bear).size(), 0)


func test_a_target_gone_before_it_resolves_leaves_the_counters_where_they_were() -> void:
	# CR 608.2b: its only target is illegal, so it does not resolve.
	var engine: MmEngine = _hero_main([Scenario.cache(), _bear()], [Scenario.free_destroy("Murder")])
	var cache: int = Scenario.permanent_named(engine, engine.hero().id, "Cache")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	assert_eq(Scenario.activate(engine, cache, [_object(bear)]), "")
	var ability: int = Scenario.stack_ids(engine)[0]

	assert_eq(Scenario.cast_and_resolve(engine, "Murder", [_object(bear)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_false(Scenario.left_stack(engine, ability).did_resolve)
	assert_eq(Scenario.counters_on(engine, cache, PLUS), 2)
	assert_eq(Scenario.events_of(engine, CountersRemovedEvent).size(), 0)


func test_a_plus_one_counter_moved_onto_a_creature_with_a_minus_one_counter_is_put_then_cancels() -> void:
	# CR 704.5q: the counter is put, so "whenever +1/+1 counters are put" triggers, and then
	# the two cancel.
	var engine: MmEngine = _hero_main([Scenario.cache(), Scenario.counter_watcher("Watcher")],
		[Scenario.free_counters("Wither", MINUS, 1)])
	var cache: int = Scenario.permanent_named(engine, engine.hero().id, "Cache")
	var watcher: int = Scenario.permanent_named(engine, engine.hero().id, "Watcher")
	assert_eq(Scenario.cast_and_resolve(engine, "Wither", [_object(watcher)]), "")
	assert_eq(Scenario.pt(engine, watcher), [1, 1])

	assert_eq(Scenario.activate(engine, cache, [_object(watcher)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, cache, PLUS), 1)
	assert_eq(Scenario.counters_on(engine, watcher, PLUS), 0)
	assert_eq(Scenario.counters_on(engine, watcher, MINUS), 0)
	assert_eq(Scenario.pt(engine, watcher), [2, 2])
	assert_eq(Scenario.triggers_of(engine, "Watcher"), 1)


func test_no_more_counters_move_than_the_first_permanent_has() -> void:
	var engine: MmEngine = _hero_main([Scenario.cache("Cache", 1, 2), _bear()], [])
	var cache: int = Scenario.permanent_named(engine, engine.hero().id, "Cache")
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")

	assert_eq(Scenario.activate(engine, cache, [_object(bear)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, cache, PLUS), 0)
	assert_eq(Scenario.counters_on(engine, bear, PLUS), 1)
	assert_eq(Scenario.pt(engine, bear), [3, 3])


func test_it_is_saved_with_its_card() -> void:
	var path: String = "user://test_moving_counters.tres"
	assert_eq(ResourceSaver.save(Scenario.cache(), path), OK)

	var loaded: MmCardDefinition = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as MmCardDefinition

	var moving: ActivatedAbility = loaded.abilities[1] as ActivatedAbility
	var move: MoveCountersEffect = moving.effects[0] as MoveCountersEffect
	assert_not_null(move)
	if move != null:
		assert_true(move.selection is SourceSelection and move.recipients is TargetSelection, "Saved as made.")
		assert_eq(move.kind, PLUS)
		assert_eq((move.amount as ConstantValue).value, 1)
	DirAccess.remove_absolute(path)


## The counters put on [param object_id], in the order they were put.
func _put_on(engine: MmEngine, object_id: int) -> Array[CountersPutEvent]:
	var found: Array[CountersPutEvent] = []
	for event: MmEvent in Scenario.events_of(engine, CountersPutEvent):
		var put: CountersPutEvent = event as CountersPutEvent
		if put.object_id == object_id:
			found.append(put)
	return found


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
