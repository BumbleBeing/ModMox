extends GutTest
## A play the engine rewinds (CR 728, ADR 0015; ADR 0020's addendum). A Djinn (after Zahid,
## Djinn of the Lamp) may be cast for {3}{W} and an untapped artifact tapped (engine ADR
## 0093). With three Elves, a Rock that taps for {W} and a 3/3 artifact Golem, the cast is
## offered: tap the Golem and the Elves and the Rock pay. But a CHEAP Agent taps its least
## valuable artifact, the Rock, and then the Elves can't pay {3}{W}, so the cast is stuck
## and rewound, and the same priority decision is pending again. The hand also holds a Golem
## and a Rock, which the cycled deck deals.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")


func test_cheap_agents_give_up_a_cast_the_engine_rewound_and_play_on() -> void:
	var engine: MmEngine = _djinn_with_a_rock_and_a_golem()
	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1))
	var agents: Dictionary[int, MmAgent] = {}
	agents[engine.hero().id] = AiAgent.new(null, AiAgent.Mode.CHEAP)
	agents[engine.villain().id] = AiAgent.new(null, AiAgent.Mode.CHEAP)
	var driver: MmEncounterDriver = MmEncounterDriver.new(copy, agents)
	driver.builds_views = false
	driver.decision_cap = 200

	var status: MmEncounterDriver.Status = driver.run_until(func(running: MmEngine) -> bool:
		return running.game_state().game_turn > 3)

	assert_eq(status, MmEncounterDriver.Status.STOPPED,
		"Handed back the decision it cast the Djinn at, the Hero's CHEAP Agent plays something else, not the Djinn again for ever.")
	assert_ne(Scenario.permanent_named(copy, copy.hero().id, "Djinn"), -1,
		"It casts the Golem and the Rock in hand instead, and with a second Rock to tap the Djinn's cast is paid.")


func test_a_play_the_engine_rewinds_scores_as_failed() -> void:
	var engine: MmEngine = _djinn_with_a_rock_and_a_golem()
	var hero_id: int = engine.hero().id
	var cast: int = Scenario.cast_index_alternative(engine.pending_decision() as PriorityDecision,
		Scenario.card_in_hand(engine, engine.hero(), "Djinn"))
	assert_ne(cast, -1, "Offered: tapping the Golem leaves the Elves and the Rock to pay.")

	var one_step: int = AiSimulation.score_answer(engine.simulation_copy(hero_id, MmRng.new(1)), cast, hero_id,
		AiProfile.new())
	var rollout: int = AiSimulation.score_rollout(engine.simulation_copy(hero_id, MmRng.new(1)), cast, hero_id,
		AiProfile.new())

	assert_eq(one_step, AiSimulation.FAILED,
		"Given in the real game it would be rewound there too, and asked again with the same AI RNG.")
	assert_eq(rollout, AiSimulation.FAILED)


## The Hero's precombat main phase on Game Turn 3 with three Elves, a Rock and a Golem, and
## a Djinn in hand.
func _djinn_with_a_rock_and_a_golem() -> MmEngine:
	var rock: MmCardDefinition = Scenario.artifact("Rock", [Scenario.tap_for_mana(MmMana.Type.WHITE, 1)])
	var golem: MmCardDefinition = Scenario.creature("Golem", 3, 3)
	golem.card_types = [MmCardTypes.CardType.ARTIFACT, MmCardTypes.CardType.CREATURE]
	var engine: MmEngine = AiScenario.ready_with([Scenario.elf(), Scenario.elf(), Scenario.elf(), rock, golem], [],
		[Scenario.djinn()])
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine
