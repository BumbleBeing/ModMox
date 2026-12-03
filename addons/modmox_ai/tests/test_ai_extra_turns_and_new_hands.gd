extends GutTest
## The Agent plays an extra turn (CR 500.7) and a shuffle of hands and graveyards into
## libraries (CR 701.24) as it plays any other card, from what its rollouts see: a rollout
## plays on through the next Game Turn, which an extra turn makes its own, and the Board
## Evaluator counts the cards in each hand (A179). It pays with three mana of one chosen
## color, as Black Lotus makes, too.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")


func test_it_takes_an_extra_turn_with_an_attacker_ready() -> void:
	var none: Array[MmCardDefinition] = []
	var engine: MmEngine = AiScenario.ready_with([AiScenario.free_alpha("grizzly_bears")], none,
		[AiScenario.free_alpha("time_walk")])
	assert_not_null(engine, "No seed gave the needed hands.")

	assert_eq(_play_the_heros_turn(engine, AiAgent.new()), "")

	var started: TurnStartedEvent = _turn_started(engine, 4)
	assert_not_null(started)
	assert_eq(started.active_player_id, engine.hero().id, "Game Turn 4 is the Hero's extra turn.")
	assert_true(started.is_extra_turn)


func test_it_refills_a_near_empty_hand_when_the_other_player_holds_a_full_one() -> void:
	var engine: MmEngine = _twister_in_a_short_hand()
	assert_not_null(engine, "No seed gave the needed hands.")
	assert_eq(engine.villain().hand.size(), 7)

	var play: int = AiScenario.ask(engine, AiAgent.new())

	assert_eq(AiScenario.cast_name(engine, play), "Timetwister")


func test_its_payment_planner_pays_with_black_lotus_when_nothing_else_can() -> void:
	# Its search cannot weigh three mana of one chosen color (AiManaSource.add_action()), so
	# the payment is ranked one action at a time, the Lotus making only a color that pays.
	var none: Array[MmCardDefinition] = []
	var engine: MmEngine = AiScenario.ready_with([AiScenario.alpha("black_lotus")], none,
		[AiScenario.alpha("hurloon_minotaur")])
	assert_not_null(engine, "No seed gave the needed hands.")
	var minotaur: int = Scenario.card_in_hand(engine, engine.hero(), "Hurloon Minotaur")
	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, minotaur)), "")

	while engine.pending_decision() is PayManaDecision:
		assert_eq(engine.submit(AiPaymentPlanner.choose(engine.game_state(), engine.pending_decision() as PayManaDecision)), "")

	assert_eq(Scenario.names(engine, engine.game_state().stack), ["Hurloon Minotaur"] as Array[String])
	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Black Lotus"), -1)


# --- Helpers ---------------------------------------------------------------------------


## The Hero's precombat main phase on Game Turn 3, holding a free Timetwister and one other
## card: they kept a hand of one, while the Villain holds seven.
func _twister_in_a_short_hand() -> MmEngine:
	var twister: MmCardDefinition = AiScenario.free_alpha("timetwister")
	var bears: MmCardDefinition = AiScenario.alpha("grizzly_bears")
	var setup: MmEncounterSetup = Scenario.setup_with(Scenario.deck_of(bears, 20, twister, 20), Scenario.cycled([]))
	setup.hero.opening_hand_size = 1
	return Scenario.find_engine(setup, func(running: MmEngine) -> bool:
		return Scenario.play_until_step(running, 3, MmTurn.Step.PRECOMBAT_MAIN) == "" \
			and Scenario.card_in_hand(running, running.hero(), "Timetwister") != -1 \
			and running.hero().hand.size() == 2)


## Answers the Hero's decisions with [param agent] and the Villain's with the default
## answers, to the end of Game Turn 3. Returns the first rejection, or "".
func _play_the_heros_turn(engine: MmEngine, agent: AiAgent) -> String:
	var answers: int = 0
	while engine.game_state().game_turn == 3 and not engine.is_over() and answers < 200:
		var decision: MmPendingDecision = engine.pending_decision()
		var answer: Variant = AiScenario.ask(engine, agent) if decision.player_id == engine.hero().id \
			else Scenario.default_answer(decision)
		var rejected: String = engine.submit(answer)
		if rejected != "":
			return rejected
		answers += 1
	return ""


func _turn_started(engine: MmEngine, game_turn: int) -> TurnStartedEvent:
	for event: MmEvent in engine.event_log():
		var started: TurnStartedEvent = event as TurnStartedEvent
		if started != null and started.game_turn == game_turn:
			return started
	return null
