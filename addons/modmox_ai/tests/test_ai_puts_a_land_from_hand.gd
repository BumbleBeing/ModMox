extends GutTest
## "{T}: You may put a basic land card from your hand onto the battlefield", as Murasa
## Rootgrazer says (engine ADR 0057's sixth addendum): a FULL Agent holding two basic lands
## plays one and puts the other onto the battlefield with the ability, so neither waits in
## its hand; its simulation sees a land worth more on the battlefield than in hand. (A CHEAP
## Agent never activates abilities.) Grazer is a 0/3 costing {0} with that ability, so
## attacking with it gains nothing.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")
const MOST_ANSWERS: int = 30


func test_it_puts_the_second_land_onto_the_battlefield() -> void:
	var agent: AiAgent = AiAgent.new()
	var engine: MmEngine = AiScenario.ready_with([_grazer()], [], [Scenario.basic_land("Forest"), Scenario.basic_land("Plains")])
	assert_not_null(engine, "No seed gave the needed hand.")
	var lands: int = _lands_on_battlefield(engine)

	# The Agent answers the Hero's decisions through the main phase; the Villain passes.
	var answers: int = 0
	while answers < MOST_ANSWERS and engine.game_state().step == MmTurn.Step.PRECOMBAT_MAIN:
		var pending: MmPendingDecision = engine.pending_decision()
		if pending == null:
			break
		if pending.player_id != engine.hero().id:
			assert_eq(Scenario.pass_priority(engine), "")
			continue
		assert_eq(AiScenario.let_answer(engine, agent), "")
		answers += 1

	assert_eq(_lands_on_battlefield(engine), lands + 2, "One played, one put with the Grazer.")


## A 0/3 costing {0}: "{T}: You may put a basic land card from your hand onto the
## battlefield."
func _grazer() -> MmCardDefinition:
	var put: PutOntoBattlefieldEffect = PutOntoBattlefieldEffect.new()
	put.filter = Scenario.basic_land_card()
	var may: MayEffect = MayEffect.new()
	may.effect = put
	var effects: Array[MmEffect] = [may]
	var costs: Array[MmCost] = [TapCost.new()]
	return Scenario.creature("Grazer", 0, 3, [Scenario.activated(Scenario.mana_cost(0), costs, effects)])


func _lands_on_battlefield(engine: MmEngine) -> int:
	var count: int = 0
	for permanent: MmGameObject in engine.game_state().battlefield.objects():
		if permanent.controller_id == engine.hero().id \
				and engine.game_state().characteristics_of(permanent).has_card_type(MmCardTypes.CardType.LAND):
			count += 1
	return count
