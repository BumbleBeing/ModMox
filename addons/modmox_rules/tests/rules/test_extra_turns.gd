extends GutTest
## "Take an extra turn after this one." (Time Walk, CR 500.7): TakeExtraTurnEffect. The
## turn is added directly after this one; extra turns are added one at a time, in APNAP order
## when several players get one at once, and the most recently added is taken first.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const Duration := MayPlayExiledEffect.Duration


func test_the_caster_takes_the_next_turn_and_then_the_opponent() -> void:
	var engine: MmEngine = _hero_main([_walk()])

	assert_eq(Scenario.cast_and_resolve(engine, "Walk"), "")
	assert_eq(Scenario.play_until_game_turn(engine, 5), "")

	var hero: int = engine.hero().id
	var villain: int = engine.villain().id
	assert_eq(_turns(engine), [
		"game 1: player %d turn 1" % hero,
		"game 2: player %d turn 1" % villain,
		"game 3: player %d turn 2" % hero,
		"game 4: player %d turn 3" % hero,
		"game 5: player %d turn 2" % villain,
	], "The extra turn is the Hero's third, and the Villain's turn comes after it.")


func test_an_extra_turn_is_a_whole_turn() -> void:
	var engine: MmEngine = _hero_main([_walk()])
	assert_eq(Scenario.cast_and_resolve(engine, "Walk"), "")
	var hand: int = engine.hero().hand.size()

	assert_eq(Scenario.play_until_step(engine, 4, Step.PRECOMBAT_MAIN), "")

	assert_eq(Scenario.steps_by_game_turn(engine)[4], [Step.UNTAP, Step.UPKEEP, Step.DRAW, Step.PRECOMBAT_MAIN])
	assert_eq(engine.hero().hand.size(), hand + 1, "Its draw step draws a card.")


func test_two_extra_turns_are_taken_one_after_the_other() -> void:
	var engine: MmEngine = _hero_main([_walk(), _walk()])

	assert_eq(Scenario.cast_and_resolve(engine, "Walk"), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Walk"), "")
	assert_eq(Scenario.play_until_game_turn(engine, 6), "")

	var hero: int = engine.hero().id
	assert_eq(_turns(engine).slice(2), [
		"game 3: player %d turn 2" % hero,
		"game 4: player %d turn 3" % hero,
		"game 5: player %d turn 4" % hero,
		"game 6: player %d turn 2" % engine.villain().id,
	])


func test_the_extra_turn_added_last_is_taken_first() -> void:
	# CR 500.7: each is added directly after this turn, so the newest comes first.
	var engine: MmEngine = _hero_main([_walk(), _gift(EachOpponentSelection.new())])

	assert_eq(Scenario.cast_and_resolve(engine, "Walk"), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")
	assert_eq(Scenario.play_until_game_turn(engine, 6), "")

	var hero: int = engine.hero().id
	var villain: int = engine.villain().id
	assert_eq(_turns(engine).slice(2), [
		"game 3: player %d turn 2" % hero,
		"game 4: player %d turn 2" % villain,
		"game 5: player %d turn 3" % hero,
		"game 6: player %d turn 3" % villain,
	])


func test_extra_turns_given_to_each_player_at_once_are_added_in_apnap_order() -> void:
	# CR 500.7: the active player's is added first, so the other player's is taken first.
	var engine: MmEngine = _hero_main([_gift(Scenario.each(IsPlayerFilter.new()))])

	assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")
	assert_eq(Scenario.play_until_game_turn(engine, 6), "")

	var hero: int = engine.hero().id
	var villain: int = engine.villain().id
	assert_eq(_turns(engine).slice(2), [
		"game 3: player %d turn 2" % hero,
		"game 4: player %d turn 2" % villain,
		"game 5: player %d turn 3" % hero,
		"game 6: player %d turn 3" % villain,
	])


func test_a_card_playable_until_the_end_of_your_next_turn_lasts_through_the_extra_turn_only() -> void:
	# Engine ADR 0100's addendum: the extra turn is the player's next turn.
	var engine: MmEngine = _exile_ready()
	assert_eq(Scenario.cast_and_resolve(engine, "Impulse"), "")
	var spark: int = Scenario.card_in_exile(engine, engine.hero(), "Spark")
	assert_ne(spark, -1, "The top card is exiled.")

	assert_eq(Scenario.cast_and_resolve(engine, "Walk"), "")
	assert_eq(Scenario.play_until_step(engine, 4, Step.UPKEEP), "")

	assert_eq(engine.game_state().object(spark).playable_through_game_turn, 4, "Fixed to the extra turn as it begins.")
	assert_ne(Scenario.cast_index(engine.pending_decision() as PriorityDecision, spark), -1, "Playable in the extra turn.")
	assert_eq(Scenario.play_until_step(engine, 5, Step.UPKEEP), "")
	assert_eq(engine.submit(0), "", "The Villain passes first in their own turn.")
	assert_eq(engine.pending_decision().player_id, engine.hero().id)
	assert_eq(Scenario.cast_index(engine.pending_decision() as PriorityDecision, spark), -1, "Not in the Villain's turn after it.")


func test_a_simulation_copy_keeps_the_extra_turn() -> void:
	var engine: MmEngine = _hero_main([_walk()])
	assert_eq(Scenario.cast_and_resolve(engine, "Walk"), "")

	var copy: MmEngine = engine.simulation_copy(engine.villain().id, MmRng.new(1))
	assert_eq(Scenario.play_until_game_turn(copy, 4), "")

	assert_eq(copy.game_state().active_player_id, engine.hero().id)


# --- Helpers ---------------------------------------------------------------------------


## A sorcery costing {0}: "Take an extra turn after this one."
func _walk() -> MmCardDefinition:
	return Scenario.sorcery("Walk", Scenario.mana_cost(0), [], [_extra_turn(YouSelection.new())])


## An instant costing {0}: "[players] take(s) an extra turn after this one."
func _gift(players: MmSelection) -> MmCardDefinition:
	return Scenario.instant("Gift", Scenario.mana_cost(0), [], [_extra_turn(players)])


func _extra_turn(players: MmSelection) -> TakeExtraTurnEffect:
	var effect: TakeExtraTurnEffect = TakeExtraTurnEffect.new()
	effect.players = players
	return effect


## An instant costing {0}: "Exile the top card of your library. You may play it until the
## end of your next turn."
func _impulse() -> MmCardDefinition:
	var exile: ExileTopOfLibraryEffect = ExileTopOfLibraryEffect.new()
	exile.amount = Scenario.constant(1)
	exile.players = YouSelection.new()
	var may_play: MayPlayExiledEffect = MayPlayExiledEffect.new()
	may_play.selection = MovedCardsSelection.new()
	may_play.duration = Duration.YOUR_NEXT_TURN
	return Scenario.instant("Impulse", Scenario.mana_cost(0), [], [exile, may_play])


## The Hero's precombat main phase on Game Turn 3, holding [param hand].
func _hero_main(hand: Array[MmCardDefinition]) -> MmEngine:
	var none: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.hero_main(none, hand)
	assert_not_null(engine, "No seed gave the needed cards.")
	return engine


## The Hero's precombat main phase on Game Turn 3 holding an Impulse and a Walk, with an
## instant, Spark, "You gain 1 life.", on top of their library.
func _exile_ready() -> MmEngine:
	var spark: MmCardDefinition = Scenario.instant("Spark", Scenario.mana_cost(0), [], [Scenario.gain_life(1, YouSelection.new())])
	var deck: Array[MmCardDefinition] = [_impulse(), _walk(), spark]
	var setup: MmEncounterSetup = Scenario.setup_with(Scenario.cycled(deck), Scenario.cycled([]))
	var none: Array[MmCardDefinition] = []
	var needed: Array[MmCardDefinition] = [deck[0], deck[1]]
	var engine: MmEngine = Scenario.top_ready(setup, none, needed, ["Spark"])
	assert_not_null(engine, "No seed gave the needed cards.")
	return engine


## Each turn begun so far, with its player and their Turn Number.
func _turns(engine: MmEngine) -> Array[String]:
	var turns: Array[String] = []
	for event: MmEvent in engine.event_log():
		if event is TurnStartedEvent:
			var started: TurnStartedEvent = event as TurnStartedEvent
			turns.append("game %d: player %d turn %d" % [started.game_turn, started.active_player_id, started.turn_number])
	return turns
