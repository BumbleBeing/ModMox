extends GutTest
## "Whenever this creature becomes the target of a spell or ability you control for the first
## time each turn", as valiant says (engine ADR 0062's addendum): a BecomesTargetTrigger with
## is_first_time_each_turn. Only the first time each turn its creature becomes the target of a
## spell or ability its controller controls triggers it, and that first time counts whether or
## not the ability triggered then. The Mouse is Scenario.valiant(), gaining its controller 5
## life.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const PLUS_ONE := MmCounter.Kind.PLUS_ONE_PLUS_ONE
const CREATURE := MmCardTypes.CardType.CREATURE

var _setup: MmEncounterSetup = null


func test_the_first_spell_aimed_at_it_triggers_it_and_a_second_that_turn_does_not() -> void:
	var engine: MmEngine = _hero_main([Scenario.valiant()], [_spur(), _spur("Second Spur")])
	var mouse: int = _mouse(engine)
	var life: int = engine.hero().life
	assert_eq(Scenario.cast(engine, _in_hand(engine, "Spur"), [MmReference.to_object(mouse)]), "")
	assert_eq(Scenario.stack_ids(engine).size(), 2, "CR 603.3: valiant goes on the stack above the spell.")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(engine.hero().life, life + 5)

	assert_eq(Scenario.cast(engine, _in_hand(engine, "Second Spur"), [MmReference.to_object(mouse)]), "")

	assert_eq(Scenario.stack_ids(engine).size(), 1, "Not its first time this turn.")
	assert_eq(Scenario.triggers_of(engine, "Mouse"), 1)


func test_an_ability_its_controller_controls_counts_as_a_spell_does() -> void:
	var engine: MmEngine = _hero_main([Scenario.valiant(), _wand()], [_spur()])
	var mouse: int = _mouse(engine)
	var wand: int = Scenario.permanent_named(engine, engine.hero().id, "Wand")
	assert_eq(Scenario.activate(engine, wand, [MmReference.to_object(mouse)]), "")
	assert_eq(Scenario.stack_ids(engine).size(), 2, "The Wand's ability set it off.")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.cast(engine, _in_hand(engine, "Spur"), [MmReference.to_object(mouse)]), "")

	assert_eq(Scenario.stack_ids(engine).size(), 1, "The ability was its first time.")


func test_an_opponents_spell_neither_triggers_it_nor_spends_its_first_time() -> void:
	var engine: MmEngine = _hero_main([Scenario.valiant()], [Scenario.free_shock("Zap", 1), _spur()], [_spur("Villain Spur")])
	var mouse: int = _mouse(engine)
	assert_eq(Scenario.cast(engine, _in_hand(engine, "Zap"), [MmReference.to_player(engine.villain().id)]), "")
	assert_eq(Scenario.pass_priority(engine), "")
	var theirs: int = Scenario.card_in_hand(engine, engine.villain(), "Villain Spur")
	assert_eq(Scenario.cast(engine, theirs, [MmReference.to_object(mouse)]), "")
	assert_eq(Scenario.stack_ids(engine).size(), 2, "Only a spell or ability you control triggers it.")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(_seen(engine, mouse, engine.hero()).first_times_passed_this_turn.size(), 0)

	assert_eq(Scenario.cast(engine, _in_hand(engine, "Spur"), [MmReference.to_object(mouse)]), "")

	assert_eq(Scenario.stack_ids(engine).size(), 2, "The Hero's first time this turn.")


func test_each_turn_brings_a_new_first_time_the_other_players_too() -> void:
	var engine: MmEngine = _hero_main([Scenario.valiant()], [_spur(), _spur("Second Spur")])
	var mouse: int = _mouse(engine)
	assert_eq(Scenario.cast(engine, _in_hand(engine, "Spur"), [MmReference.to_object(mouse)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.play_until_step(engine, 4, Step.UPKEEP), "")
	assert_eq(_seen(engine, mouse, engine.hero()).first_times_passed_this_turn.size(), 0, "A new turn.")
	assert_eq(Scenario.pass_priority(engine), "", "The Villain has priority first in their own turn.")

	assert_eq(Scenario.cast(engine, _in_hand(engine, "Second Spur"), [MmReference.to_object(mouse)]), "")

	assert_eq(Scenario.stack_ids(engine).size(), 2, "Its first time in the Villain's turn.")
	assert_eq(Scenario.triggers_of(engine, "Mouse"), 2)


func test_its_first_time_counts_though_it_had_lost_all_abilities_then() -> void:
	var engine: MmEngine = _hero_main([Scenario.valiant()],
		[Scenario.scream(), _spur(), Scenario.free_disenchant("Disenchant"), _spur("Second Spur")])
	var mouse: int = _mouse(engine)
	assert_eq(Scenario.cast(engine, _in_hand(engine, "Scream"), [MmReference.to_object(mouse)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.triggers_of(engine, "Mouse"), 1, "It still had valiant as the Scream was aimed at it.")
	assert_eq(Scenario.play_until_step(engine, 5, Step.PRECOMBAT_MAIN), "")
	assert_eq(Scenario.cast(engine, _in_hand(engine, "Spur"), [MmReference.to_object(mouse)]), "")
	assert_eq(Scenario.stack_ids(engine).size(), 1, "It has lost all abilities.")
	assert_eq(Scenario.resolve_stack(engine), "")
	var scream: int = Scenario.permanent_named(engine, engine.hero().id, "Scream")
	assert_eq(Scenario.cast(engine, _in_hand(engine, "Disenchant"), [MmReference.to_object(scream)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(_seen(engine, mouse, engine.hero()).first_times_passed_this_turn, [0] as Array[int],
		"It has valiant again, and its first time this turn has passed.")

	assert_eq(Scenario.cast(engine, _in_hand(engine, "Second Spur"), [MmReference.to_object(mouse)]), "")

	assert_eq(Scenario.stack_ids(engine).size(), 1, "Its first time this turn came while it had no abilities.")
	assert_eq(Scenario.triggers_of(engine, "Mouse"), 1)


func test_one_that_left_and_returned_is_a_new_object_with_a_first_time_of_its_own() -> void:
	# ADR 0008: a zone change makes a new object.
	var engine: MmEngine = _hero_main([Scenario.valiant()], [_spur(), Scenario.free_bounce("Bounce"), _spur("Second Spur")])
	var mouse: int = _mouse(engine)
	assert_eq(Scenario.cast(engine, _in_hand(engine, "Spur"), [MmReference.to_object(mouse)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.cast(engine, _in_hand(engine, "Bounce"), [MmReference.to_object(mouse)]), "")
	assert_eq(Scenario.stack_ids(engine).size(), 1, "The Bounce was its second time.")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Mouse"), "")
	var returned: int = _mouse(engine)
	assert_ne(returned, mouse)

	assert_eq(Scenario.cast(engine, _in_hand(engine, "Second Spur"), [MmReference.to_object(returned)]), "")

	assert_eq(Scenario.stack_ids(engine).size(), 2)
	assert_eq(Scenario.triggers_of(engine, "Mouse"), 2)


func test_a_canceled_cast_never_made_it_the_target() -> void:
	# CR 728: a canceled cast is rewound as if it never began.
	var dear_spur: MmCardDefinition = Scenario.instant("Dear Spur", Scenario.mana_cost(1), [Scenario.target(Scenario.of_type(CREATURE))],
		[Scenario.put_counters(PLUS_ONE, 1, Scenario.targeted(0))])
	var engine: MmEngine = _hero_main([Scenario.valiant(), Scenario.mana_bird()], [dear_spur, _spur()])
	var priority: PriorityDecision = engine.pending_decision() as PriorityDecision
	assert_eq(engine.submit(Scenario.cast_index(priority, _in_hand(engine, "Dear Spur"))), "")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(_mouse(engine))), "")
	assert_true(engine.pending_decision() is PayManaDecision)
	assert_eq(engine.cancel_cast(), "")

	assert_eq(Scenario.cast(engine, _in_hand(engine, "Spur"), [MmReference.to_object(_mouse(engine))]), "")

	assert_eq(Scenario.stack_ids(engine).size(), 2, "Its first time this turn.")


func test_one_spell_aimed_at_it_through_two_target_words_triggers_it_once() -> void:
	# CR 601.2c: one object may be chosen once for each instance of the word "target".
	var engine: MmEngine = _hero_main([Scenario.valiant()], [_twin_spur()])
	var mouse: int = _mouse(engine)

	assert_eq(Scenario.cast(engine, _in_hand(engine, "Twin Spur"), [MmReference.to_object(mouse), MmReference.to_object(mouse)]), "")

	assert_eq(Scenario.stack_ids(engine).size(), 2)
	assert_eq(Scenario.triggers_of(engine, "Mouse"), 1)


func test_the_views_copies_and_replays_know_its_first_time_has_passed() -> void:
	var engine: MmEngine = _hero_main([Scenario.valiant()], [_spur(), _spur("Second Spur")])
	var mouse: int = _mouse(engine)
	assert_eq(_seen(engine, mouse, engine.hero()).first_times_passed_this_turn.size(), 0)
	assert_eq(Scenario.cast(engine, _in_hand(engine, "Spur"), [MmReference.to_object(mouse)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var mine: MmObjectView = _seen(engine, mouse, engine.hero())
	var theirs: MmObjectView = _seen(engine, mouse, engine.villain())
	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1), true)
	var replayed: MmEngine = MmEngine.replay(_setup, engine.decision_log())

	assert_eq(mine.first_times_passed_this_turn, [0] as Array[int])
	assert_eq(theirs.first_times_passed_this_turn, [0] as Array[int], "Public, like the permanent.")
	assert_eq(replayed.fingerprint(), engine.fingerprint())
	assert_eq(Scenario.cast(copy, _in_hand(copy, "Second Spur"), [MmReference.to_object(mouse)]), "")
	assert_eq(Scenario.stack_ids(copy).size(), 1, "A Simulation Copy knows its first time has passed.")


func test_it_is_saved_with_its_card() -> void:
	var path: String = "user://test_becomes_target_for_the_first_time_each_turn.tres"
	assert_eq(ResourceSaver.save(Scenario.valiant(), path), OK)

	var loaded: MmCardDefinition = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as MmCardDefinition

	var trigger: BecomesTargetTrigger = (loaded.abilities[0] as TriggeredAbility).trigger as BecomesTargetTrigger
	assert_true(trigger.is_first_time_each_turn)
	assert_eq(trigger.whose, MmTrigger.Whose.YOU)
	DirAccess.remove_absolute(path)


# --- Helpers ---------------------------------------------------------------------------


## An instant costing {0}: "Put a +1/+1 counter on target creature."
func _spur(card_name: String = "Spur") -> MmCardDefinition:
	return Scenario.free_counters(card_name, PLUS_ONE, 1)


## An instant costing {0}: "Put a +1/+1 counter on target creature. Put a +1/+1 counter on
## target creature."
func _twin_spur() -> MmCardDefinition:
	return Scenario.instant("Twin Spur", Scenario.mana_cost(0),
		[Scenario.target(Scenario.of_type(CREATURE)), Scenario.target(Scenario.of_type(CREATURE))],
		[Scenario.put_counters(PLUS_ONE, 1, Scenario.targeted(0)), Scenario.put_counters(PLUS_ONE, 1, Scenario.targeted(1))])


## An artifact costing {0}: "{0}: Put a +1/+1 counter on target creature."
func _wand() -> MmCardDefinition:
	return Scenario.artifact("Wand", [Scenario.activated(Scenario.mana_cost(0), [],
		[Scenario.put_counters(PLUS_ONE, 1, Scenario.targeted(0))], [Scenario.target(Scenario.of_type(CREATURE))])])


## The Hero's Mouse on the battlefield.
func _mouse(engine: MmEngine) -> int:
	return Scenario.permanent_named(engine, engine.hero().id, "Mouse")


## The Hero's card named [param card_name] in hand.
func _in_hand(engine: MmEngine, card_name: String) -> int:
	return Scenario.card_in_hand(engine, engine.hero(), card_name)


## The permanent [param object_id] as [param player] sees it.
func _seen(engine: MmEngine, object_id: int, player: MmPlayer) -> MmObjectView:
	return Scenario.seen(engine.view_for(player), object_id)


## The Hero in their first main phase of Game Turn 3 with [param hero_permanents] cast on
## Game Turn 1, holding [param hand], and the Villain holding [param villain_hand].
func _hero_main(hero_permanents: Array[MmCardDefinition], hand: Array[MmCardDefinition],
		villain_hand: Array[MmCardDefinition] = []) -> MmEngine:
	var no_cards: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_permanents, no_cards, hand, villain_hand)
	_setup = setup
	var engine: MmEngine = Scenario.permanents_ready_with(setup, hero_permanents, no_cards, hand, villain_hand, 3,
		Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
