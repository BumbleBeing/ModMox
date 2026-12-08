extends GutTest
## The Agent divides what a spell divides among its targets (engine ADR 0115): one to each,
## then damage lethal to the most valuable first, and counters onto the most valuable. Which
## targets to choose is weighed by simulation, as any "up to" is. A triggered ability's
## division is answered the same way (engine ADR 0115's second addendum).

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")
const PLUS_ONE: MmCounter.Kind = MmCounter.Kind.PLUS_ONE_PLUS_ONE


func test_damage_is_lethal_to_the_most_valuable_first_and_the_rest_goes_onto_one_standing() -> void:
	var engine: MmEngine = Scenario.hero_main([Scenario.creature("Wurm", 6, 4)],
		[Scenario.free_onslaught()], [Scenario.creature("Giant", 3, 3), Scenario.creature("Angel", 5, 5)])
	assert_not_null(engine)
	var giant: int = Scenario.permanent_named(engine, engine.villain().id, "Giant")
	var angel: int = Scenario.permanent_named(engine, engine.villain().id, "Angel")
	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision,
		Scenario.card_in_hand(engine, engine.hero(), "Onslaught"))), "")
	assert_eq(Scenario.choose_targets(engine, [MmReference.to_object(giant), MmReference.to_object(angel)]), "")
	var agent: AiAgent = AiAgent.new()

	assert_eq(AiScenario.ask(engine, agent), [1, 5], "The Angel's 5 first; the Giant keeps the one it must have.")
	assert_eq(agent.explain(), AiAgent.Reason.KILL_MOST_VALUABLE)


func test_counters_go_one_to_each_and_the_rest_onto_the_most_valuable() -> void:
	var engine: MmEngine = Scenario.hero_main([Scenario.creature("Elves", 1, 1), Scenario.creature("Wurm", 6, 4)],
		[Scenario.free_storm()])
	assert_not_null(engine)
	var elves: int = Scenario.permanent_named(engine, engine.hero().id, "Elves")
	var wurm: int = Scenario.permanent_named(engine, engine.hero().id, "Wurm")
	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision,
		Scenario.card_in_hand(engine, engine.hero(), "Storm"))), "")
	assert_eq(Scenario.choose_targets(engine, [MmReference.to_object(elves), MmReference.to_object(wurm)]), "")
	var agent: AiAgent = AiAgent.new()

	assert_eq(AiScenario.ask(engine, agent), [1, 3])
	assert_eq(agent.explain(), AiAgent.Reason.MOST_VALUABLE_GETS_THE_REST)


func test_monstrous_onslaught_is_cast_to_kill_two_creatures() -> void:
	var engine: MmEngine = AiScenario.ready_with([Scenario.creature("Wurm", 6, 4)],
		[Scenario.creature("Giant", 3, 3), Scenario.creature("Knight", 3, 3)], [Scenario.free_onslaught()])
	assert_not_null(engine)
	var agent: AiAgent = AiAgent.new()

	assert_true(_casts(engine, agent, "Onslaught"))
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.permanents_named(engine, engine.villain().id, "Giant").size(), 0)
	assert_eq(Scenario.permanents_named(engine, engine.villain().id, "Knight").size(), 0)
	assert_ne(Scenario.permanent_named(engine, engine.hero().id, "Wurm"), -1, "It spares its own Wurm.")


func test_storm_the_seedcore_is_cast_on_its_own_creatures() -> void:
	var engine: MmEngine = AiScenario.ready_with([Scenario.creature("Bears", 2, 2), Scenario.creature("Elves", 1, 1)],
		[], [Scenario.free_storm()])
	assert_not_null(engine)
	var agent: AiAgent = AiAgent.new()

	assert_true(_casts(engine, agent, "Storm"))
	assert_eq(Scenario.resolve_stack(engine), "")

	var counters: int = 0
	for card_name: String in ["Bears", "Elves"]:
		counters += Scenario.counters_on(engine, Scenario.permanent_named(engine, engine.hero().id, card_name), PLUS_ONE)
	assert_eq(counters, 4)


func test_a_triggers_counters_go_one_to_each_and_the_rest_onto_the_most_valuable() -> void:
	var engine: MmEngine = _caller_killed()
	assert_not_null(engine)
	if engine == null:
		return
	var elves: int = Scenario.permanent_named(engine, engine.hero().id, "Elves")
	var wurm: int = Scenario.permanent_named(engine, engine.hero().id, "Wurm")
	assert_eq(Scenario.choose_targets(engine, [MmReference.to_object(elves), MmReference.to_object(wurm)]), "")
	var agent: AiAgent = AiAgent.new()

	assert_eq(AiScenario.ask(engine, agent), [1, 2])
	assert_eq(agent.explain(), AiAgent.Reason.MOST_VALUABLE_GETS_THE_REST)


func test_a_dying_creatures_counters_all_go_onto_its_controllers_own_creatures() -> void:
	var engine: MmEngine = _caller_killed()
	assert_not_null(engine)
	if engine == null:
		return
	var elves: int = Scenario.permanent_named(engine, engine.hero().id, "Elves")
	var wurm: int = Scenario.permanent_named(engine, engine.hero().id, "Wurm")
	var giant: int = Scenario.permanent_named(engine, engine.villain().id, "Giant")
	var agent: AiAgent = AiAgent.new()

	while not engine.pending_decision() is PriorityDecision:
		assert_eq(engine.submit(AiScenario.ask(engine, agent)), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, elves, PLUS_ONE) + Scenario.counters_on(engine, wurm, PLUS_ONE), 3,
		"All three, none lost to choosing no target.")
	assert_eq(Scenario.counters_on(engine, giant, PLUS_ONE), 0)


## Lets [param agent] play the Hero's priority until it casts [param card_name], answering
## every choice of the cast; false if it never does.
func _casts(engine: MmEngine, agent: AiAgent, card_name: String) -> bool:
	for answered: int in 6:
		if not engine.pending_decision() is PriorityDecision or engine.pending_decision().player_id != engine.hero().id:
			return false
		var play: int = AiScenario.ask(engine, agent)
		var is_it: bool = AiScenario.cast_name(engine, play) == card_name
		assert_eq(engine.submit(play), "")
		if is_it:
			while not engine.pending_decision() is PriorityDecision:
				assert_eq(engine.submit(AiScenario.ask(engine, agent)), "")
			return true
		Scenario.resolve_stack(engine)
	return false


## A 2/2 after Quirion Beastcaller's dies trigger: "When this creature dies, distribute X
## +1/+1 counters among any number of target creatures you control, where X is the number of
## +1/+1 counters on this creature."
func _caller() -> MmCardDefinition:
	var itself: SourceSelection = SourceSelection.new()
	itself.is_as_it_last_existed = true
	return Scenario.creature("Caller", 2, 2, [Scenario.triggered(Scenario.dies(IsSourceFilter.new()),
		[Scenario.divided_counters(PLUS_ONE, Scenario.targeted(0))],
		[Scenario.divided(Scenario.any_number_of_targets(Scenario.creature_you_control()), Scenario.counters_of(PLUS_ONE, itself))])])


## The Hero's Caller with three +1/+1 counters, beside Elves and a Wurm, killed: its dies
## trigger is asking the Hero for its targets. Null if no seed gave the hand.
func _caller_killed() -> MmEngine:
	var engine: MmEngine = Scenario.hero_main([_caller(), Scenario.creature("Elves", 1, 1), Scenario.creature("Wurm", 6, 4)],
		[Scenario.free_counters("Grow", PLUS_ONE, 3), Scenario.free_destroy("Kill")], [Scenario.creature("Giant", 3, 3)])
	if engine == null:
		return null
	var caller: MmReference = MmReference.to_object(Scenario.permanent_named(engine, engine.hero().id, "Caller"))
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Grow"), [caller]), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Kill"), [caller]), "")
	assert_eq(Scenario.autoplay(engine, func(running: MmEngine) -> bool:
		return running.pending_decision() is ChooseTargetsDecision), "")
	return engine
