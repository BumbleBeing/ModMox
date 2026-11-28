extends GutTest
## Simulation Copies (ADR 0020): an engine to look ahead on, as one player might imagine the
## game, that never affects the real one.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const CardType := MmCardTypes.CardType


func test_playing_on_a_copy_never_changes_the_real_game() -> void:
	var engine: MmEngine = _engine_in_main_phase()
	var before: String = engine.fingerprint()

	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1))
	Scenario.play_until_game_turn(copy, 4, true)

	assert_eq(engine.fingerprint(), before)
	assert_eq(copy.game_state().game_turn, 4)


func test_a_copy_starts_with_an_empty_event_log_and_no_undo() -> void:
	var engine: MmEngine = _engine_in_main_phase()

	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1))
	var events_at_copy: int = copy.event_log().size()
	Scenario.play_first_land(copy)

	assert_true(copy.is_simulation())
	assert_false(engine.is_simulation())
	assert_eq(events_at_copy, 0)
	assert_gt(copy.event_log().size(), 0)
	assert_false(copy.can_undo())
	assert_eq(copy.undo(), "Nothing can be undone past this point.")


func test_a_copy_counts_the_decisions_made_before_it() -> void:
	var engine: MmEngine = _engine_in_main_phase()

	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1))
	Scenario.play_first_land(copy)

	assert_eq(copy.decision_count(), engine.decision_count() + 1)
	assert_eq(copy.decision_log().size(), 1)


func test_a_copy_redeals_only_what_the_viewer_cannot_see() -> void:
	var engine: MmEngine = _engine_in_main_phase()
	var real: MmGameState = engine.game_state()

	var first: MmGameState = engine.simulation_copy(engine.villain().id, MmRng.new(1)).game_state()
	var second: MmGameState = engine.simulation_copy(engine.villain().id, MmRng.new(2)).game_state()

	for copy: MmGameState in [first, second]:
		assert_eq(_card_ids(copy.player(1).hand), _card_ids(real.player(1).hand), "The viewer's own hand is known.")
		assert_eq(copy.player(0).hand.object_ids(), real.player(0).hand.object_ids(), "Objects keep their IDs.")
		assert_eq(copy.player(0).library.size(), real.player(0).library.size())
		assert_eq(copy.player(1).library.size(), real.player(1).library.size())
		assert_eq(_sorted(_card_ids(copy.player(0).hand) + _card_ids(copy.player(0).library)),
			_sorted(_card_ids(real.player(0).hand) + _card_ids(real.player(0).library)), "The same cards, re-dealt.")
	assert_ne(_card_ids(first.player(0).hand) + _card_ids(first.player(0).library),
		_card_ids(second.player(0).hand) + _card_ids(second.player(0).library))
	assert_ne(_card_ids(first.player(1).library), _card_ids(second.player(1).library),
		"The viewer does not know their own library's order either.")


func test_a_known_card_stays_where_it_is_when_its_viewer_redeals() -> void:
	# ADR 0020: only what the viewer's Player View hides is re-dealt.
	var engine: MmEngine = MmEngine.start(Scenario.setup())
	for answer: KeepOrMulliganDecision.Choice in [KeepOrMulliganDecision.Choice.MULLIGAN, KeepOrMulliganDecision.Choice.KEEP,
			KeepOrMulliganDecision.Choice.KEEP]:
		engine.submit(answer)
	var bottom: ChooseCardsToBottomDecision = engine.pending_decision() as ChooseCardsToBottomDecision
	engine.submit([bottom.candidate_ids[3]])
	var known: MmGameObject = engine.hero().library.objects().back()

	for rng_seed: int in range(1, 6):
		var copy: MmGameState = engine.simulation_copy(engine.hero().id, MmRng.new(rng_seed)).game_state()
		assert_eq((copy.player(0).library.objects().back() as MmGameObject).card_id, known.card_id, "Seed %d" % rng_seed)


func test_a_top_card_its_viewer_may_look_at_stays_on_top_and_only_for_them() -> void:
	var lookout: MmCardDefinition = Scenario.lookout()
	var setup: MmEncounterSetup = Scenario.setup_with(Scenario.cycled([lookout, Scenario.creature("Cub", 2, 2),
		Scenario.creature("Brute", 3, 3)]), Scenario.cycled([]))
	var engine: MmEngine = Scenario.find_engine(setup, func(running: MmEngine) -> bool:
		return Scenario.play_until_step(running, 1, Step.PRECOMBAT_MAIN) == "" \
			and Scenario.cast_and_resolve(running, "Lookout") == "" \
			and Scenario.play_until_step(running, 3, Step.PRECOMBAT_MAIN) == "")
	var top: int = engine.hero().library.top().card_id

	var redealt_by_the_villain: bool = false
	for rng_seed: int in range(1, 9):
		var mine: MmGameState = engine.simulation_copy(engine.hero().id, MmRng.new(rng_seed)).game_state()
		var theirs: MmGameState = engine.simulation_copy(engine.villain().id, MmRng.new(rng_seed)).game_state()
		assert_eq(mine.player(0).library.top().card_id, top, "ADR 0054: the Hero looks at it.")
		redealt_by_the_villain = redealt_by_the_villain or theirs.player(0).library.top().card_id != top

	assert_true(redealt_by_the_villain, "The Villain never sees it, so it is re-dealt for them.")


func test_a_revealed_top_card_stays_on_top_for_either_player() -> void:
	var engine: MmEngine = _courser_in_main_phase([])
	var top: int = engine.hero().library.top().card_id

	for rng_seed: int in range(1, 9):
		for viewer: MmPlayer in [engine.hero(), engine.villain()]:
			var copy: MmGameState = engine.simulation_copy(viewer.id, MmRng.new(rng_seed)).game_state()
			assert_eq(copy.player(0).library.top().card_id, top, "ADR 0054's addendum: both see it. Seed %d" % rng_seed)


func test_a_card_drawn_from_a_revealed_top_stays_in_hand_for_the_other_player() -> void:
	var peek: MmCardDefinition = Scenario.free_draw("Peek", 1)
	var engine: MmEngine = _courser_in_main_phase([peek])
	var drawn: int = engine.hero().library.top().card_id
	assert_eq(Scenario.cast_and_resolve(engine, "Peek", [MmReference.to_player(engine.hero().id)]), "")

	for rng_seed: int in range(1, 9):
		var theirs: MmGameState = engine.simulation_copy(engine.villain().id, MmRng.new(rng_seed)).game_state()
		var held: Array[int] = []
		for card: MmGameObject in theirs.player(0).hand.objects():
			held.append(card.card_id)
		assert_has(held, drawn, "ADR 0057: a Known Card is never re-dealt. Seed %d" % rng_seed)


func test_a_redealt_card_keeps_its_own_definition() -> void:
	var engine: MmEngine = _engine_in_main_phase()

	var copy: MmGameState = engine.simulation_copy(engine.villain().id, MmRng.new(3)).game_state()

	for card: MmGameObject in copy.player(0).hand.objects() + copy.player(0).library.objects():
		assert_eq(card.definition.name, copy.run_card_of(card).base.name)


func test_a_copy_reseeds_the_game_rng() -> void:
	var engine: MmEngine = _engine_in_main_phase()

	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1))

	assert_ne(copy.game_state().game_rng.describe_state(), engine.game_state().game_rng.describe_state())


func test_states_differing_only_in_hidden_cards_are_redealt_identically() -> void:
	# The fairness property (A155): the re-deal never depends on where the hidden cards were.
	var engine: MmEngine = _engine_in_main_phase()
	var real: MmGameState = engine.game_state().duplicate_state()
	var rearranged: MmGameState = engine.game_state().duplicate_state()
	rearranged.randomize_hidden_cards(engine.villain().id, MmRng.new(99))
	assert_ne(_card_ids(rearranged.player(0).hand), _card_ids(real.player(0).hand))

	real.randomize_hidden_cards(engine.villain().id, MmRng.new(5))
	rearranged.randomize_hidden_cards(engine.villain().id, MmRng.new(5))

	assert_eq(rearranged.fingerprint(), real.fingerprint())


func test_a_copy_can_keep_its_hidden_cards() -> void:
	var engine: MmEngine = _engine_in_main_phase()

	var copy: MmGameState = engine.simulation_copy(engine.villain().id, MmRng.new(1), true).game_state()

	assert_eq(_card_ids(copy.player(0).hand), _card_ids(engine.game_state().player(0).hand))


func test_triggers_that_look_back_work_on_a_copy() -> void:
	# The copy starts with an empty event log, so trigger detection must never read further
	# back than the current batch (ADR 0017, ADR 0020).
	var watcher: MmCardDefinition = Scenario.artifact("Watcher", [Scenario.triggered(
		Scenario.dies(Scenario.of_type(CardType.CREATURE)), [Scenario.gain_life(1, Scenario.you())])])
	var goblin: MmCardDefinition = Scenario.creature("Goblin", 1, 1)
	var shock: MmCardDefinition = Scenario.free_shock("Shock", 3)
	var no_extras: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup([watcher], [goblin], [shock]),
		[watcher], [goblin], [shock], no_extras, 3, Step.PRECOMBAT_MAIN)
	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1), true)
	var target: int = Scenario.permanent_named(copy, copy.villain().id, "Goblin")

	assert_eq(Scenario.cast_and_resolve(copy, "Shock", [MmReference.to_object(target)]), "")
	assert_eq(Scenario.resolve_stack(copy), "")

	assert_eq(copy.hero().life, 21)
	assert_eq(engine.hero().life, 20)


func test_a_cast_begun_on_a_copy_can_still_be_canceled() -> void:
	var engine: MmEngine = Scenario.find_engine(Scenario.setup_with(
		Scenario.deck_of(Scenario.basic_land("Mountain"), 20, Scenario.bolt(), 20),
		Scenario.deck_of(Scenario.basic_land("Mountain"), 20, Scenario.bolt(), 20)),
		func(running: MmEngine) -> bool: return Scenario.ready_in_main(running, 3, 1, "Bolt"))
	assert_not_null(engine)
	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1), true)
	var before: String = copy.fingerprint()

	assert_eq(copy.submit(Scenario.cast_index(copy.pending_decision() as PriorityDecision,
		Scenario.card_in_hand(copy, copy.hero(), "Bolt"))), "")
	assert_true(copy.is_casting())

	assert_eq(copy.cancel_cast(), "")
	assert_eq(copy.fingerprint(), before)


func test_a_cast_begun_before_the_copy_cannot_be_canceled_on_it() -> void:
	var engine: MmEngine = Scenario.find_engine(Scenario.setup_with(
		Scenario.deck_of(Scenario.basic_land("Mountain"), 20, Scenario.bolt(), 20),
		Scenario.deck_of(Scenario.basic_land("Mountain"), 20, Scenario.bolt(), 20)),
		func(running: MmEngine) -> bool: return Scenario.ready_in_main(running, 3, 1, "Bolt"))
	assert_not_null(engine)
	engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision,
		Scenario.card_in_hand(engine, engine.hero(), "Bolt")))
	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1), true)
	var before: String = copy.fingerprint()

	assert_eq(copy.cancel_cast(), "This cast began before this Simulation Copy was made.")
	assert_eq(copy.fingerprint(), before)
	assert_eq(engine.cancel_cast(), "", "The real engine still can.")


func _engine_in_main_phase() -> MmEngine:
	var engine: MmEngine = MmEngine.start(Scenario.setup_with(
		Scenario.deck_of(Scenario.basic_land("Forest"), 20, Scenario.vanilla("Bear"), 20),
		Scenario.deck_of(Scenario.basic_land("Forest"), 20, Scenario.vanilla("Bear"), 20), Scenario.Rule.HERO_STARTS, 11))
	assert_eq(Scenario.play_until_step(engine, 3, Step.PRECOMBAT_MAIN, true), "")
	return engine


## The Hero's first main phase of Game Turn 3, with a Courser cast on Game Turn 1 and
## [param hand] in hand. The Hero's deck cycles through a Courser, two creatures and
## [param hand].
func _courser_in_main_phase(hand: Array[MmCardDefinition]) -> MmEngine:
	var deck: Array[MmCardDefinition] = [Scenario.courser(), Scenario.creature("Cub", 2, 2), Scenario.creature("Brute", 3, 3)]
	deck.append_array(hand)
	var setup: MmEncounterSetup = Scenario.setup_with(Scenario.cycled(deck), Scenario.cycled([]))
	var engine: MmEngine = Scenario.top_ready(setup, [Scenario.courser()], hand, [])
	assert_not_null(engine, "No seed gave the needed cards.")
	return engine


func _card_ids(zone: MmZone) -> Array[int]:
	return Scenario.card_ids(zone)


func _sorted(ids: Array) -> Array:
	var copy: Array = ids.duplicate()
	copy.sort()
	return copy
