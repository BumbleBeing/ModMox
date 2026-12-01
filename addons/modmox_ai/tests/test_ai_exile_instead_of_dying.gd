extends GutTest
## The Agent and Malicious Malfunction's "All creatures get -2/-2 until end of turn. If a
## creature would die this turn, exile it instead." (CR 614.1a): its one-step simulation sees
## which creatures the sweep takes, so it is cast when it takes more of the other player's
## than of the Agent's own, and held otherwise.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")


func test_the_sweep_is_cast_when_it_takes_more_of_the_other_players_creatures() -> void:
	var engine: MmEngine = AiScenario.ready_with([Scenario.creature("Ogre", 3, 3)],
		[Scenario.creature("Wolf", 2, 2), Scenario.creature("Squire", 1, 1)], [Scenario.free_malfunction()])
	assert_not_null(engine, "No seed gave the needed hand.")

	var play: int = AiScenario.ask(engine, AiAgent.new())

	assert_eq(AiScenario.cast_name(engine, play), "Malfunction")


func test_the_sweep_is_held_when_it_takes_more_of_the_agents_own_creatures() -> void:
	var engine: MmEngine = AiScenario.ready_with([Scenario.creature("Wolf", 2, 2), Scenario.creature("Squire", 1, 1)],
		[Scenario.creature("Ogre", 3, 3)], [Scenario.free_malfunction()])
	assert_not_null(engine, "No seed gave the needed hand.")
	assert_true(Scenario.offers_cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Malfunction")))

	var play: int = AiScenario.ask(engine, AiAgent.new())

	assert_ne(AiScenario.cast_name(engine, play), "Malfunction")
