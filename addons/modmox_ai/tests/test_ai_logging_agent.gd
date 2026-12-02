extends GutTest
## The AI Log (AiLoggingAgent): the Villain's Agent wrapped so that every answer it gives is
## written down with why, so a bad play in a playtest can be read back afterwards. It never
## changes an answer.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")
const FOLDER: String = "user://test_ai_logging_agent/"
const WRITTEN_AT: String = "2026-11-25T16:50:00"


func after_each() -> void:
	if DirAccess.dir_exists_absolute(FOLDER):
		for file: String in DirAccess.get_files_at(FOLDER):
			DirAccess.remove_absolute(FOLDER + file)
		DirAccess.remove_absolute(FOLDER)


func test_it_answers_exactly_as_the_agent_it_wraps() -> void:
	var engine: MmEngine = _bolt_and_bears()
	var plain: AiAgent = AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy())
	var logged: AiLoggingAgent = AiLoggingAgent.new(AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy()))

	var expected: Variant = AiScenario.ask(engine, plain)

	assert_eq(_ask(engine, logged), expected)


## The Hero, in their precombat main phase on Game Turn 3, holding a free Lightning Bolt with
## the Villain's Grizzly Bears on the battlefield.
func _bolt_and_bears() -> MmEngine:
	var engine: MmEngine = AiScenario.ready_with([], [AiScenario.free_alpha("grizzly_bears")], [AiScenario.free_alpha("lightning_bolt")])
	assert_not_null(engine)
	return engine


func _ask(engine: MmEngine, agent: AiLoggingAgent) -> Variant:
	var decision: MmPendingDecision = engine.pending_decision()
	return agent.answer(decision, engine.view_for(engine.game_state().player(decision.player_id)),
		engine.simulation_source_for(decision.player_id))
