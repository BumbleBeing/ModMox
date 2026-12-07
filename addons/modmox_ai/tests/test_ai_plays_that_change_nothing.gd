extends GutTest
## A play that changes nothing lasting ties passing, and a tie keeps passing (ADR 0020's
## addendum of 2026-12-06): a pump is judged once it has worn off, whatever its Timing Tag,
## and passing and playing are scored at the same moment, once the step is over.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")
const Step := MmTurn.Step

const LION: String = "res://content/cards/salvat_2005/whitemane_lion.tres"
const STRAY: String = "res://content/cards/war_of_the_spark/charmed_stray.tres"
const PLAINS: String = "res://content/cards/alpha/plains.tres"
const PARRY: String = "res://content/cards/aetherdrift/lightshield_parry.tres"
const STRIKE: String = "res://content/cards/khans_of_tarkir/defiant_strike.tres"


# --- Pumps ---------------------------------------------------------------------------

func test_easy_holds_a_pump_when_the_heros_spell_is_not_removal() -> void:
	for step: Step in [Step.PRECOMBAT_MAIN, Step.POSTCOMBAT_MAIN]:
		var engine: MmEngine = _with_the_heros_bear_on_the_stack(step)
		assert_not_null(engine, "No seed gave the needed hands.")

		var play: int = AiScenario.ask(engine, AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy()))

		assert_ne(AiScenario.cast_name(engine, play), "Lightshield Parry",
			"%s: +2/+2 on the Stray is gone by the end of the turn, and the Bear is no threat to it." % Step.find_key(step))


func test_a_pump_that_only_lasts_the_turn_adds_nothing_in_its_controllers_upkeep() -> void:
	var engine: MmEngine = _defiant_strike_in_its_own_upkeep()
	assert_not_null(engine, "No seed gave the needed hands.")

	for difficulty: AiDifficulty in [AiDifficulty.easy(), AiDifficulty.normal()]:
		var play: int = AiScenario.ask(engine, AiAgent.new(null, AiAgent.Mode.FULL, difficulty))

		assert_true(AiScenario.action_at(engine, play) is PassAction,
			"The Stray cannot attack into the Giants, so +1/+0 is worth nothing, whatever the draw.")


# --- Whitemane Lion ------------------------------------------------------------------

func test_whitemane_lion_is_held_when_it_would_only_return_itself() -> void:
	for spot: Array in [[5, Step.UPKEEP, "the Hero's upkeep"], [4, Step.END, "its own end step"]]:
		for level: String in ["easy", "normal", "hard"]:
			var engine: MmEngine = _lion_engine_at(spot[0], spot[1], true)
			assert_not_null(engine, "No seed gave the needed hands.")

			var play: int = AiScenario.ask(engine, AiAgent.new(null, AiAgent.Mode.FULL, _difficulty(level)))

			assert_true(AiScenario.action_at(engine, play) is PassAction,
				"%s, in %s: returning the Lion changes nothing, and returning the Stray loses its turn on the battlefield." % [level, spot[2]])


func test_passing_and_a_play_that_changes_nothing_score_the_same_in_every_step() -> void:
	var spots: Array = [[4, Step.PRECOMBAT_MAIN], [4, Step.BEGINNING_OF_COMBAT], [4, Step.POSTCOMBAT_MAIN],
		[4, Step.END], [5, Step.UPKEEP], [5, Step.DRAW], [5, Step.PRECOMBAT_MAIN], [5, Step.BEGINNING_OF_COMBAT],
		[5, Step.POSTCOMBAT_MAIN], [5, Step.END], [6, Step.UPKEEP], [6, Step.DRAW]]
	for spot: Array in spots:
		var engine: MmEngine = _lion_engine_at(spot[0], spot[1], false)
		assert_not_null(engine, "No seed gave the needed hands.")
		var decision: PriorityDecision = engine.pending_decision() as PriorityDecision
		var me: int = decision.player_id
		var lion: int = Scenario.cast_index(decision, Scenario.card_in_hand(engine, engine.villain(), "Whitemane Lion"))
		assert_ne(lion, -1)
		var scores: Array[int] = []
		for answer: int in [Scenario.pass_index(decision), lion]:
			var copy: MmEngine = engine.simulation_source_for(me).simulation_copy(MmRng.new(7))
			scores.append(AiSimulation.score_answer(copy, answer, me, AiProfile.new(), 1, AiSimulation.Horizon.STEP))

		assert_eq(scores[1], scores[0], "Game Turn %d, %s: the Lion returns itself." % [spot[0], Step.find_key(spot[1])])


# --- Setups --------------------------------------------------------------------------

func _difficulty(level: String) -> AiDifficulty:
	return {"easy": AiDifficulty.easy(), "normal": AiDifficulty.normal(), "hard": AiDifficulty.hard()}[level]


## The Villain with Charmed Stray and two Plains, and Lightshield Parry in hand, with
## priority in the Hero's [param step] on Game Turn 5 while the Hero's Bear spell is on the
## stack.
func _with_the_heros_bear_on_the_stack(step: Step) -> MmEngine:
	var bear: MmCardDefinition = Scenario.creature("Bear", 2, 2)
	var setup: MmEncounterSetup = Scenario.setup_with(Scenario.cycled([bear]),
		Scenario.cycled([load(STRAY), load(PARRY), load(PLAINS), load(PLAINS)]))
	var engine: MmEngine = Scenario.find_engine(setup, func(running: MmEngine) -> bool:
		if Scenario.play_until_step(running, 2, Step.PRECOMBAT_MAIN) != "" or Scenario.play_first_land(running) == -1:
			return false
		if Scenario.cast_and_resolve(running, "Charmed Stray") != "" or Scenario.resolve_stack(running) != "":
			return false
		if Scenario.play_until_step(running, 4, Step.PRECOMBAT_MAIN) != "" or Scenario.play_first_land(running) == -1:
			return false
		return Scenario.card_in_hand(running, running.villain(), "Lightshield Parry") != -1 \
			and Scenario.permanents_named(running, running.villain().id, "Plains").size() == 2)
	if engine == null:
		return null
	Scenario.play_until_step(engine, 5, step)
	if Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Bear")) != "":
		return null
	AiScenario.pass_to(engine, engine.villain().id, PriorityDecision)
	return engine


## The Villain in its own upkeep on Game Turn 4, with Charmed Stray, a Plains and Defiant
## Strike in hand, facing two 5/5 Giants.
func _defiant_strike_in_its_own_upkeep() -> MmEngine:
	var giant: MmCardDefinition = Scenario.creature("Giant", 5, 5)
	var setup: MmEncounterSetup = Scenario.setup_with(Scenario.cycled([giant]),
		Scenario.cycled([load(STRAY), load(STRIKE), load(PLAINS), load(PLAINS)]))
	var engine: MmEngine = Scenario.find_engine(setup, func(running: MmEngine) -> bool:
		if Scenario.play_until_step(running, 1, Step.PRECOMBAT_MAIN) != "":
			return false
		if Scenario.cast_and_resolve(running, "Giant") != "" or Scenario.resolve_stack(running) != "":
			return false
		if Scenario.play_until_step(running, 2, Step.PRECOMBAT_MAIN) != "" or Scenario.play_first_land(running) == -1:
			return false
		if Scenario.cast_and_resolve(running, "Charmed Stray") != "" or Scenario.resolve_stack(running) != "":
			return false
		if Scenario.play_until_step(running, 3, Step.PRECOMBAT_MAIN) != "":
			return false
		if Scenario.cast_and_resolve(running, "Giant") != "" or Scenario.resolve_stack(running) != "":
			return false
		if Scenario.play_until_step(running, 4, Step.UPKEEP) != "":
			return false
		return Scenario.card_in_hand(running, running.villain(), "Defiant Strike") != -1)
	if engine == null:
		return null
	AiScenario.pass_to(engine, engine.villain().id, PriorityDecision)
	return engine


## Hero: a Bear on Game Turns 1 and 3, and in hand only Hulks it cannot cast, so a play
## that hands it priority again gives it nothing to do. Villain: a Plains on Game Turns 2
## and 4, Charmed Stray on Game Turn 2 [param with_stray], and Whitemane Lion in hand. The
## Villain has priority with an empty stack in [param step] of [param game_turn].
func _lion_engine_at(game_turn: int, step: Step, with_stray: bool) -> MmEngine:
	var bear: MmCardDefinition = Scenario.creature("Bear", 2, 2)
	var hulk: MmCardDefinition = Scenario.creature("Hulk", 9, 9, [], Scenario.mana_cost(9))
	var villain_cards: Array[MmCardDefinition] = [load(LION), load(PLAINS), load(PLAINS)]
	if with_stray:
		villain_cards.push_front(load(STRAY))
	var setup: MmEncounterSetup = Scenario.setup_with(Scenario.cycled([bear, hulk, hulk, hulk]), Scenario.cycled(villain_cards))
	return Scenario.find_engine(setup, func(running: MmEngine) -> bool:
		if Scenario.play_until_step(running, 1, Step.PRECOMBAT_MAIN) != "":
			return false
		if Scenario.cast_and_resolve(running, "Bear") != "" or Scenario.resolve_stack(running) != "":
			return false
		if Scenario.play_until_step(running, 2, Step.PRECOMBAT_MAIN) != "" or Scenario.play_first_land(running) == -1:
			return false
		if with_stray and (Scenario.cast_and_resolve(running, "Charmed Stray") != "" or Scenario.resolve_stack(running) != ""):
			return false
		if Scenario.play_until_step(running, 3, Step.PRECOMBAT_MAIN) != "":
			return false
		if Scenario.cast_and_resolve(running, "Bear") != "" or Scenario.resolve_stack(running) != "":
			return false
		if Scenario.play_until_step(running, 4, Step.PRECOMBAT_MAIN) != "" or Scenario.play_first_land(running) == -1:
			return false
		if not (game_turn == 4 and step == Step.PRECOMBAT_MAIN) and Scenario.play_until_step(running, game_turn, step) != "":
			return false
		if AiScenario.pass_to(running, running.villain().id, PriorityDecision) != "":
			return false
		return Scenario.card_in_hand(running, running.villain(), "Whitemane Lion") != -1 \
			and Scenario.permanents_named(running, running.villain().id, "Plains").size() == 2 \
			and Scenario.card_in_hand(running, running.hero(), "Bear") == -1)
