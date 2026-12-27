extends GutTest
## A permanent spell whose own enters trigger waits to be the Nth spell its controller casts
## this turn, as Codespell Cleric's "When this creature enters, if it was the second spell you
## cast this turn, put a +1/+1 counter on target creature" does (engine ADR 0083's fifth
## addendum): the Agent weighs another play followed by it (AiAgent._plan_follow_ups()), so it
## casts the other spell first and the Cleric puts its counter.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")


func test_it_casts_another_spell_first_so_the_cleric_puts_its_counter() -> void:
	var engine: MmEngine = _hero_main()
	var agent: AiAgent = AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy())

	var first: int = _first_play(engine, agent)

	assert_eq(AiScenario.cast_name(engine, first), "Feast", "Cast first, the Cleric would put no counter.")
	assert_eq(engine.submit(first), "")
	_let_the_agent_play(engine, agent)
	assert_eq(Scenario.permanents_named(engine, engine.hero().id, "Cleric").size(), 1)
	assert_eq(Scenario.triggers_of(engine, "Cleric"), 1)
	assert_eq(_counters_on_the_heros_creatures(engine), 1)


## The Hero in their main phase on Game Turn 3, holding the deck's one Cleric
## (Scenario.cleric()) and a Feast, a sorcery costing {0}: "You gain 1 life."; the rest of the
## deck is Feasts and Plains, so no other Cleric is in hand.
func _hero_main() -> MmEngine:
	var feast: MmCardDefinition = Scenario.sorcery("Feast", Scenario.mana_cost(0), [], [Scenario.gain_life(1, Scenario.you())])
	var cleric: MmCardDefinition = Scenario.cleric()
	var deck: Array[MmCardDefinition] = Scenario.copies(Scenario.basic_land("Plains"), 27)
	deck.append_array(Scenario.copies(feast, 12))
	deck.append(cleric)
	var no_cards: Array[MmCardDefinition] = []
	var hand: Array[MmCardDefinition] = [cleric, feast]
	var setup: MmEncounterSetup = Scenario.setup_with(deck, Scenario.cycled(no_cards))
	var engine: MmEngine = Scenario.permanents_ready_with(setup, no_cards, no_cards, hand, no_cards, 3,
		MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine


## [param agent]'s first answer to the Hero's priority that is not a land play, unsubmitted;
## any land it plays first is played.
func _first_play(engine: MmEngine, agent: AiAgent) -> int:
	var answer: int = AiScenario.ask(engine, agent)
	while AiScenario.action_at(engine, answer) is PlayLandAction:
		assert_eq(engine.submit(answer), "")
		answer = AiScenario.ask(engine, agent)
	return answer


## Lets [param agent] answer every Hero decision until the Hero's main phase ends.
func _let_the_agent_play(engine: MmEngine, agent: AiAgent) -> void:
	for attempt: int in 40:
		if engine.game_state().step != MmTurn.Step.PRECOMBAT_MAIN:
			return
		var pending: MmPendingDecision = engine.pending_decision()
		if pending == null or pending.player_id != engine.hero().id:
			assert_eq(Scenario.pass_priority(engine), "")
			continue
		assert_eq(AiScenario.let_answer(engine, agent), "")


## The +1/+1 counters on the creatures the Hero controls.
func _counters_on_the_heros_creatures(engine: MmEngine) -> int:
	var total: int = 0
	for permanent: MmGameObject in engine.game_state().battlefield.objects():
		if permanent.controller_id == engine.hero().id:
			total += permanent.counters_of(MmCounter.Kind.PLUS_ONE_PLUS_ONE)
	return total
