extends GutTest
## The Agent casts a spell overloaded when that does more than casting it for its mana cost
## (CR 702.96, engine ADR 0126): the overloaded cast is one of the engine's legal actions,
## simulated as any other.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")
const W: MmMana.Type = MmMana.Type.WHITE


func test_rise_and_shine_is_cast_overloaded_when_that_animates_every_artifact_instead_of_one() -> void:
	# Three Elders, each tapping for {W}{W}, pay {3}{W}{W}, which makes the Lamp, the Relic
	# and the Idol 4/4s, where {1}{W} makes one of them.
	var rise: MmCardDefinition = Scenario.free_rise("Rise", Scenario.mana_cost(1, [W]), Scenario.mana_cost(3, [W, W]))
	var permanents: Array[MmCardDefinition] = [_elder(), _elder(), _elder(), Scenario.artifact("Lamp", []),
		Scenario.artifact("Relic", []), Scenario.artifact("Idol", [])]
	var engine: MmEngine = AiScenario.ready_with(permanents, [], [rise])
	assert_not_null(engine)
	var agent: AiAgent = AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy())

	var play: CastSpellAction = AiScenario.action_at(engine, AiScenario.ask(engine, agent)) as CastSpellAction

	assert_not_null(play)
	assert_eq(engine.game_state().characteristics_of(engine.game_state().object(play.object_id)).name, "Rise")
	assert_true(play.is_overloaded)


## A 1/1 creature costing {0}: "{T}: Add {W}{W}."
func _elder() -> MmCardDefinition:
	return Scenario.creature("Elder", 1, 1, [Scenario.tap_for_mana(W, 2)])
