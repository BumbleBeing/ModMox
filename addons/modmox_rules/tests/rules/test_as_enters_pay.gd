extends GutTest
## "As this land enters, you may pay 2 life. If you don't, it enters tapped." (CR 614.1c,
## 614.12), as on Temple Garden. Played, its controller is asked a ChooseYesOrNoDecision
## with an entry cost before it moves, while it is still in the hand, and the zone change
## carries the answer (ADR 0052). Paying life is losing it, and only a player with at least
## that much life can pay (CR 119.4). Put onto the battlefield by an effect, such as a search
## or a return, it is asked the same way, still where it is coming from, one land after
## another; a land put there "tapped" is not asked about, since paying would change nothing.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const Reason := ZoneChangeEvent.Reason
const SHOCK := "Shock Forest Plains"
const YES := ChooseYesOrNoDecision.Choice.YES
const NO := ChooseYesOrNoDecision.Choice.NO

## The setup _hero_main() last started from, for a replay.
var _setup: MmEncounterSetup = null


func test_playing_it_asks_its_controller_before_it_enters() -> void:
	var engine: MmEngine = _hero_main()
	var hero: MmPlayer = engine.hero()
	var in_hand: int = Scenario.card_in_hand(engine, hero, SHOCK)

	assert_eq(engine.submit(Scenario.play_land_index(engine.pending_decision() as PriorityDecision, in_hand)), "")

	var asked: ChooseYesOrNoDecision = engine.pending_decision() as ChooseYesOrNoDecision
	assert_not_null(asked, "CR 614.12: asked before it enters.")
	assert_eq(asked.player_id, hero.id)
	assert_eq(asked.entering_object_id, in_hand)
	assert_true(asked.entry_cost is PayLifeCost)
	assert_eq((asked.entry_cost as PayLifeCost).amount, 2)
	assert_null(asked.cost, "Nothing to pay in mana.")
	assert_eq(asked.stack_object_id, 0, "Nothing on the stack asks it.")
	assert_eq(engine.game_state().object(in_hand).zone(), hero.hand, "It waits in the hand while asked.")
	assert_eq(Scenario.permanent_named(engine, hero.id, SHOCK), -1)


func test_paying_2_life_has_it_enter_untapped() -> void:
	var engine: MmEngine = _hero_main()
	var hero: MmPlayer = engine.hero()
	var life: int = hero.life
	_play_shock(engine)

	assert_eq(engine.submit(YES), "")

	var land: int = Scenario.permanent_named(engine, hero.id, SHOCK)
	assert_false(engine.game_state().object(land).is_tapped)
	assert_eq(hero.life, life - 2, "CR 119.4: paying life is losing it.")
	var log: Array[MmEvent] = engine.event_log()
	var lost_at: int = log.find(Scenario.events_of(engine, LifeLostEvent).back())
	var moved_at: int = log.find(_played(engine))
	assert_true(lost_at != -1 and lost_at < moved_at, "The life is paid as it enters, before the move.")
	assert_false(_played(engine).tapped_on_arrival)
	assert_true(_played(engine).entry_cost_paid)
	assert_ne(Scenario.activate_index(engine.pending_decision() as PriorityDecision, land), -1, "Its mana is there this turn.")


func test_not_paying_has_it_enter_tapped() -> void:
	var engine: MmEngine = _hero_main()
	var hero: MmPlayer = engine.hero()
	var life: int = hero.life
	_play_shock(engine)

	assert_eq(engine.submit(NO), "")

	var land: int = Scenario.permanent_named(engine, hero.id, SHOCK)
	assert_true(engine.game_state().object(land).is_tapped, "CR 614.1c")
	assert_eq(hero.life, life)
	assert_true(_played(engine).tapped_on_arrival)
	assert_eq(Scenario.events_of(engine, LifeLostEvent).size(), 0)


func test_after_answering_the_player_keeps_priority_with_no_land_play_left() -> void:
	var engine: MmEngine = _hero_main()
	var hero: MmPlayer = engine.hero()
	_play_shock(engine)

	assert_eq(engine.submit(YES), "")

	var priority: PriorityDecision = engine.pending_decision() as PriorityDecision
	assert_not_null(priority, "CR 305.1: playing a land is a special action, and the player keeps priority.")
	assert_eq(priority.player_id, hero.id)
	assert_eq(priority.actions.filter(func(action: MmAction) -> bool: return action is PlayLandAction).size(), 0,
		"One land play a turn, used by this one.")


func test_with_less_life_than_the_cost_nothing_is_asked_and_it_enters_tapped() -> void:
	var engine: MmEngine = _hero_main(1)
	var hero: MmPlayer = engine.hero()
	assert_eq(hero.life, 1)

	_play_shock(engine)

	assert_true(engine.pending_decision() is PriorityDecision, "CR 119.4: 1 life can't pay 2.")
	assert_true(engine.game_state().object(Scenario.permanent_named(engine, hero.id, SHOCK)).is_tapped)
	assert_eq(hero.life, 1)


func test_an_answer_that_is_not_yes_or_no_is_refused() -> void:
	var engine: MmEngine = _hero_main()
	_play_shock(engine)

	assert_ne(engine.submit(2), "")

	assert_true(engine.pending_decision() is ChooseYesOrNoDecision)
	assert_eq(Scenario.permanent_named(engine, engine.hero().id, SHOCK), -1)


func test_a_copy_made_while_asked_answers_as_the_original_does() -> void:
	# A FULL Agent copies the encounter while the question waits.
	for answer: int in [YES, NO]:
		var engine: MmEngine = _hero_main()
		_play_shock(engine)
		var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1))

		assert_eq(copy.submit(answer), "")

		var land: int = Scenario.permanent_named(copy, copy.hero().id, SHOCK)
		assert_eq(copy.game_state().object(land).is_tapped, answer == NO)
		assert_eq(copy.hero().life, engine.hero().life - (2 if answer == YES else 0))
		assert_true(engine.pending_decision() is ChooseYesOrNoDecision, "The original still waits.")


func test_undo_takes_back_the_land_play() -> void:
	var engine: MmEngine = _hero_main()
	var hero: MmPlayer = engine.hero()
	_play_shock(engine)

	assert_eq(engine.undo(), "")

	assert_true(engine.pending_decision() is PriorityDecision)
	assert_ne(Scenario.card_in_hand(engine, hero, SHOCK), -1)


func test_found_by_a_search_it_is_asked_about_in_the_library_where_only_the_searcher_sees_it() -> void:
	var engine: MmEngine = _hero_main(20, [Scenario.free_land_fetch()])
	var hero: MmPlayer = engine.hero()

	var found: int = _find_shocks(engine, 1)[0]

	var asked: ChooseYesOrNoDecision = engine.pending_decision() as ChooseYesOrNoDecision
	assert_not_null(asked, "CR 614.12: asked however it enters.")
	if asked == null:
		return
	assert_eq(asked.player_id, hero.id)
	assert_eq(asked.entering_object_id, found)
	assert_eq((asked.entry_cost as PayLifeCost).amount, 2)
	assert_eq(engine.game_state().object(found).zone(), hero.library, "It has not moved yet.")
	assert_eq(_seen_in_library(engine, hero), [found] as Array[int], "The searcher sees what they are asked about.")
	assert_eq(_seen_in_library(engine, engine.villain()), [] as Array[int], "The other player does not.")


func test_found_by_a_search_and_paid_for_it_enters_untapped() -> void:
	var engine: MmEngine = _hero_main(20, [Scenario.free_land_fetch()])
	var hero: MmPlayer = engine.hero()
	_find_shocks(engine, 1)

	assert_eq(engine.submit(YES), "")

	assert_false(engine.game_state().object(Scenario.permanent_named(engine, hero.id, SHOCK)).is_tapped)
	assert_eq(hero.life, 18)
	assert_true(engine.pending_decision() is PriorityDecision, "Asked once, and the search is done.")
	assert_eq(MmEngine.replay(_setup, engine.decision_log()).fingerprint(), engine.fingerprint())


func test_found_by_a_search_and_not_paid_for_it_enters_tapped() -> void:
	var engine: MmEngine = _hero_main(20, [Scenario.free_land_fetch()])
	var hero: MmPlayer = engine.hero()
	_find_shocks(engine, 1)

	assert_eq(engine.submit(NO), "")

	assert_true(engine.game_state().object(Scenario.permanent_named(engine, hero.id, SHOCK)).is_tapped)
	assert_eq(hero.life, 20)
	assert_true(engine.pending_decision() is PriorityDecision)


func test_returned_to_the_battlefield_it_is_asked_about_too() -> void:
	var engine: MmEngine = _hero_main(20, [_blink_land()])
	var hero: MmPlayer = engine.hero()
	_play_shock(engine)
	assert_eq(engine.submit(NO), "")
	var land: int = Scenario.permanent_named(engine, hero.id, SHOCK)
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, hero, "Blink"), [MmReference.to_object(land)]), "")

	assert_eq(_pass_until_asked(engine), "")

	var asked: ChooseYesOrNoDecision = engine.pending_decision() as ChooseYesOrNoDecision
	assert_not_null(asked)
	if asked == null:
		return
	assert_eq(engine.game_state().object(asked.entering_object_id).zone(), engine.game_state().exile)
	assert_eq(engine.submit(YES), "")
	assert_false(engine.game_state().object(Scenario.permanent_named(engine, hero.id, SHOCK)).is_tapped)
	assert_eq(hero.life, 18)


func test_two_entering_at_once_are_asked_about_in_turn_while_the_player_can_pay() -> void:
	# 5 life pays for both, 3 only for the first: paid as it is said yes to.
	for life: int in [5, 3]:
		var engine: MmEngine = _hero_main(life, [Scenario.free_land_fetch()])
		var hero: MmPlayer = engine.hero()
		var found: Array[int] = _find_shocks(engine, 2)
		assert_eq((engine.pending_decision() as ChooseYesOrNoDecision).entering_object_id, found[0])

		assert_eq(engine.submit(YES), "")

		assert_eq(hero.life, life - 2)
		var second: ChooseYesOrNoDecision = engine.pending_decision() as ChooseYesOrNoDecision
		assert_eq(second != null, life == 5, "CR 119.4: 1 life can't pay 2.")
		if second != null:
			assert_eq(second.entering_object_id, found[1])
			assert_eq(engine.game_state().object(found[0]).zone(), hero.library, "They enter together, once both are answered.")
			assert_eq(engine.submit(YES), "")
		var untapped: int = 0
		var entered: Array[ZoneChangeEvent] = []
		for event: ZoneChangeEvent in _found_by_search(engine):
			entered.append(event)
			untapped += 0 if engine.game_state().object(event.new_object_id).is_tapped else 1
		assert_eq(entered.size(), 2)
		assert_eq(entered[0].batch, entered[1].batch)
		assert_eq(untapped, 2 if life == 5 else 1)


func test_found_with_less_life_than_the_cost_nothing_is_asked_and_it_enters_tapped() -> void:
	var engine: MmEngine = _hero_main(1, [Scenario.free_land_fetch()])

	_find_shocks(engine, 1)

	assert_true(engine.pending_decision() is PriorityDecision)
	assert_true(engine.game_state().object(Scenario.permanent_named(engine, engine.hero().id, SHOCK)).is_tapped)


func test_put_onto_the_battlefield_tapped_it_is_not_asked_about() -> void:
	var fetch: MmCardDefinition = Scenario.free_seek("Land Fetch",
		Scenario.search(Scenario.of_type(MmCardTypes.CardType.LAND), 2, MmZone.Kind.BATTLEFIELD, false, true))
	var engine: MmEngine = _hero_main(20, [fetch])

	_find_shocks(engine, 1)

	assert_true(engine.pending_decision() is PriorityDecision, "It enters tapped whether or not 2 life is paid.")
	assert_true(engine.game_state().object(Scenario.permanent_named(engine, engine.hero().id, SHOCK)).is_tapped)
	assert_eq(engine.hero().life, 20)


func test_a_copy_made_while_found_lands_are_asked_about_puts_the_same_lands_there() -> void:
	# Both lands wait in the library, whose other cards the copy deals again.
	for answer: int in [YES, NO]:
		var engine: MmEngine = _hero_main(20, [Scenario.free_land_fetch()])
		_find_shocks(engine, 2)
		var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1))

		assert_eq(copy.submit(answer), "")
		assert_eq(copy.submit(answer), "")

		var entered: Array[String] = []
		for event: ZoneChangeEvent in _found_by_search(copy):
			var land: MmGameObject = copy.game_state().object(event.new_object_id)
			entered.append(copy.game_state().characteristics_of(land).name)
			assert_eq(land.is_tapped, answer == NO)
		assert_eq(entered, [SHOCK, SHOCK] as Array[String])
		assert_eq(copy.hero().life, 16 if answer == YES else 20)
		assert_true(engine.pending_decision() is ChooseYesOrNoDecision, "The original still waits.")


func _play_shock(engine: MmEngine) -> void:
	var in_hand: int = Scenario.card_in_hand(engine, engine.hero(), SHOCK)
	assert_eq(engine.submit(Scenario.play_land_index(engine.pending_decision() as PriorityDecision, in_hand)), "")


## Casts the Land Fetch and finds [param count] Shock Forest Plains, whose IDs it returns.
func _find_shocks(engine: MmEngine, count: int) -> Array[int]:
	assert_eq(Scenario.cast_to_search(engine, "Land Fetch"), "")
	var search: ChooseCardsInLibraryDecision = engine.pending_decision() as ChooseCardsInLibraryDecision
	var found: Array[int] = []
	for id: int in search.candidate_ids:
		if found.size() < count and engine.game_state().characteristics_of(engine.game_state().object(id)).name == SHOCK:
			found.append(id)
	assert_eq(found.size(), count, "Enough of them in the library.")
	assert_eq(engine.submit(found), "")
	return found


## Passes priority until the entry question is asked or the stack is empty.
func _pass_until_asked(engine: MmEngine) -> String:
	return Scenario.autoplay(engine, func(running: MmEngine) -> bool:
		var asked: ChooseYesOrNoDecision = running.pending_decision() as ChooseYesOrNoDecision
		return (asked != null and asked.entry_cost != null) \
			or (running.game_state().stack.is_empty() and running.pending_decision() is PriorityDecision))


## An instant costing {0}: "Exile target land, then return it to the battlefield under its
## owner's control."
func _blink_land() -> MmCardDefinition:
	return Scenario.instant("Blink", Scenario.mana_cost(0), [Scenario.target(Scenario.of_type(MmCardTypes.CardType.LAND))],
		[Scenario.exile(Scenario.targeted(0)), Scenario.return_to_battlefield(ExiledWithSourceSelection.new())])


## The IDs of the cards in the Hero's library that [param player] sees now.
func _seen_in_library(engine: MmEngine, player: MmPlayer) -> Array[int]:
	var ids: Array[int] = []
	for seen: MmObjectView in engine.view_for(player).libraries[engine.hero().id]:
		if seen != null:
			ids.append(seen.id)
	return ids


## The moves of the cards a search put somewhere, in order.
func _found_by_search(engine: MmEngine) -> Array[ZoneChangeEvent]:
	var found: Array[ZoneChangeEvent] = []
	for event: MmEvent in engine.event_log():
		var moved: ZoneChangeEvent = event as ZoneChangeEvent
		if moved != null and moved.reason == Reason.SEARCH:
			found.append(moved)
	return found


func _played(engine: MmEngine) -> ZoneChangeEvent:
	var found: ZoneChangeEvent = null
	for event: MmEvent in engine.event_log():
		var moved: ZoneChangeEvent = event as ZoneChangeEvent
		if moved != null and moved.reason == Reason.PLAY_LAND:
			found = moved
	return found


## Stops in the Hero's precombat main phase of Game Turn 3 at [param life] life, with no
## land played this turn and a Shock Forest Plains and [param hero_extras] in hand. The
## Hero's library holds more of them.
func _hero_main(life: int = 20, hero_extras: Array[MmCardDefinition] = []) -> MmEngine:
	var in_hand: Array[MmCardDefinition] = [Scenario.shock_land("Forest", "Plains")]
	in_hand.append_array(hero_extras)
	var none: Array[MmCardDefinition] = []
	var deck: Array[MmCardDefinition] = in_hand.duplicate()
	deck.append(Scenario.shock_land("Forest", "Plains"))
	var setup: MmEncounterSetup = Scenario.combat_setup(none, none, deck)
	setup.hero.starting_life = life
	_setup = setup
	var engine: MmEngine = Scenario.permanents_ready_with(setup, none, none, in_hand, none, 3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
