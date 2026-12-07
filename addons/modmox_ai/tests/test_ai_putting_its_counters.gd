extends GutTest
## The Agent and "put its counters on target creature you control" (CR 122.8, engine ADR
## 0096's second addendum), Dockworker Drone's "dies" ability. Its counters may harm what they
## reach: a Drone the Hero has given two -1/-1 counters dies holding them with its +1/+1
## counter (CR 704.3), and the Agent must put all three on one of its own creatures. It puts
## them where they cost it least, on the 4/4 they shrink rather than the 1/1 they would kill.
## Drone is a 1/1 costing {0} with Dockworker Drone's abilities; Ogre a 4/4, Squire a 1/1 and
## Bear a 2/2, each costing {0}.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")


func test_it_puts_counters_that_shrink_on_the_creature_they_do_not_kill() -> void:
	# The Squire first, so it is the first candidate and a pick by place alone would be wrong.
	var villain_permanents: Array[MmCardDefinition] = [Scenario.drone(), Scenario.creature("Squire", 1, 1),
		Scenario.creature("Ogre", 4, 4)]
	var engine: MmEngine = AiScenario.ready_with([Scenario.creature("Bear", 2, 2)], villain_permanents,
		[Scenario.free_counters("Wither", MmCounter.Kind.MINUS_ONE_MINUS_ONE, 2)])
	assert_not_null(engine, "No seed gave the needed hand.")
	var drone: int = Scenario.permanent_named(engine, engine.villain().id, "Drone")
	assert_eq(Scenario.cast_and_resolve(engine, "Wither", [MmReference.to_object(drone)]), "")
	var asked: ChooseTargetDecision = engine.pending_decision() as ChooseTargetDecision
	assert_true(asked != null and asked.player_id == engine.villain().id, "Its trigger asks the Villain for a target.")
	var ogre: MmReference = MmReference.to_object(Scenario.permanent_named(engine, engine.villain().id, "Ogre"))
	assert_false(asked.candidates[0].equals(ogre), "The Squire is the first candidate.")

	for agent: AiAgent in _agents():
		assert_true(AiScenario.chosen_target(engine, AiScenario.ask(engine, agent)).equals(ogre), agent.explain_detail())


## A CHEAP Agent, and a FULL one that simulates each target.
func _agents() -> Array[AiAgent]:
	return [AiAgent.new(null, AiAgent.Mode.CHEAP), AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy())]
