extends GutTest
## What the Agent finds with a search (ADR 0057): always as many cards as it may. A CHEAP
## Agent finds the basic land of the color its hand most lacks; a FULL Agent simulates one
## card of each name it could find.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")


func test_a_cheap_agent_finds_the_basic_land_its_hand_lacks() -> void:
	var engine: MmEngine = _searching_with_white_in_hand()
	var cheap: AiAgent = AiAgent.new(null, AiAgent.Mode.CHEAP)

	var found: Array = AiScenario.ask(engine, cheap)

	assert_eq(found.size(), 1)
	assert_eq(engine.game_state().characteristics_of(engine.game_state().object(found[0])).name, "Plains",
		"Its Knight costs {W}{W}, and it controls only Forests.")
	assert_eq(engine.submit(found), "")


func test_a_full_agent_finds_one_card_and_says_it_compared_them() -> void:
	var engine: MmEngine = _searching_with_white_in_hand()
	var easy: AiAgent = AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy())

	var found: Array = AiScenario.ask(engine, easy)

	assert_eq(found.size(), 1, "As many as it may.")
	assert_eq(easy.explain(), AiAgent.Reason.BEST_SCORE)
	assert_eq(engine.submit(found), "")


func test_with_nothing_to_find_the_agent_finds_nothing() -> void:
	var plains_only: SearchLibraryEffect = Scenario.search(Scenario.all_of([Scenario.basic_land_card(), Scenario.has_subtype("Island")]))
	var engine: MmEngine = _searching_with_white_in_hand(plains_only)
	var cheap: AiAgent = AiAgent.new(null, AiAgent.Mode.CHEAP)

	var found: Array = AiScenario.ask(engine, cheap)

	assert_eq(found, [])
	assert_eq(cheap.explain(), AiAgent.Reason.ONLY_CHOICE)


func test_the_agent_names_itself_as_the_target_player_who_searches_and_counters_its_own_creature() -> void:
	# Engine ADR 0057's second addendum, after Fertilid's Favor: nothing in it is harmful,
	# so the Agent aims it all at its own side.
	var engine: MmEngine = AiScenario.ready_with([Scenario.creature("Bear", 2, 2)], [Scenario.creature("Wolf", 2, 2)],
		[_free_favor(), Scenario.basic_land("Forest")])
	assert_not_null(engine)
	var agent: AiAgent = AiAgent.new()

	var casts_favor: bool = false
	for answered: int in 6:
		if not engine.pending_decision() is PriorityDecision or engine.pending_decision().player_id != engine.hero().id:
			break
		var play: int = AiScenario.ask(engine, agent)
		casts_favor = AiScenario.cast_name(engine, play) == "Favor"
		assert_eq(engine.submit(play), "")
		if casts_favor:
			break
		Scenario.resolve_stack(engine)
	assert_true(casts_favor, "It casts the Favor in its main phase.")
	if not casts_favor:
		return

	assert_eq(AiScenario.chosen_target(engine, AiScenario.ask(engine, agent)).id, engine.hero().id, "It searches its own library.")
	assert_eq(AiScenario.let_answer(engine, agent), "")
	var counters_on: ChooseTargetsDecision = engine.pending_decision() as ChooseTargetsDecision
	assert_not_null(counters_on)
	if counters_on == null:
		return
	var chosen: Array = AiScenario.ask(engine, agent)
	assert_eq(chosen.size(), 1)
	assert_eq(counters_on.candidates[chosen[0]].id, Scenario.permanent_named(engine, engine.hero().id, "Bear"))


## "Target player searches their library for a basic land card, puts it onto the
## battlefield tapped, then shuffles. Put two +1/+1 counters on up to one target artifact or
## creature.", Fertilid's Favor as a sorcery costing {0}.
func _free_favor() -> MmCardDefinition:
	var searching: SearchLibraryEffect = Scenario.search(Scenario.basic_land_card(), 1, MmZone.Kind.BATTLEFIELD, false, true)
	searching.players = Scenario.targeted(0)
	var artifact_or_creature: MmFilter = Scenario.any_of([Scenario.of_type(MmCardTypes.CardType.ARTIFACT), Scenario.of_type(MmCardTypes.CardType.CREATURE)])
	return Scenario.sorcery("Favor", Scenario.mana_cost(0), [Scenario.target_player(), Scenario.up_to_targets(artifact_or_creature, 1)],
		[searching, Scenario.put_counters(MmCounter.Kind.PLUS_ONE_PLUS_ONE, 2, Scenario.targeted(1))])


func test_after_a_creature_died_the_agent_puts_the_land_it_found_onto_the_battlefield() -> void:
	# Engine ADR 0057's third addendum, after Caravan Vigil: a land on the battlefield beats one
	# in hand, by either Agent.
	for mode: AiAgent.Mode in [AiAgent.Mode.FULL, AiAgent.Mode.CHEAP]:
		var searching: SearchLibraryEffect = Scenario.search(Scenario.basic_land_card())
		searching.instead_condition = Scenario.died_this_turn(Scenario.of_type(MmCardTypes.CardType.CREATURE), MmTrigger.Whose.ANY)
		var vigil: MmCardDefinition = Scenario.sorcery("Vigil", Scenario.mana_cost(0), [], [searching])
		var cards: Array[MmCardDefinition] = Scenario.cycled([vigil, Scenario.basic_land("Forest"), Scenario.creature("Wisp", 0, 0)])
		var engine: MmEngine = Scenario.find_engine(Scenario.setup_with(cards, Scenario.cycled([])), func(running: MmEngine) -> bool:
			return Scenario.ready_in_main(running, 1, 0, "Vigil") and Scenario.card_in_hand(running, running.hero(), "Wisp") != -1)
		assert_not_null(engine)
		assert_eq(Scenario.cast_and_resolve(engine, "Wisp"), "", "A 0/0: it dies as it enters.")
		assert_eq(Scenario.cast_to_search(engine, "Vigil"), "")
		var agent: AiAgent = AiAgent.new(null, mode)
		assert_eq(AiScenario.let_answer(engine, agent), "", "It finds a Forest.")
		assert_true(engine.pending_decision() is ChooseYesOrNoDecision)

		assert_eq(AiScenario.ask(engine, agent), ChooseYesOrNoDecision.Choice.YES)


## The Hero searching with a Seek in their first main phase, holding a Knight costing
## {W}{W}, having played a Forest, with Forests and Plains in their library.
func _searching_with_white_in_hand(effect: SearchLibraryEffect = null) -> MmEngine:
	var knight: MmCardDefinition = Scenario.creature("Knight", 2, 2)
	knight.mana_cost = Scenario.mana_cost(0, [MmMana.Type.WHITE, MmMana.Type.WHITE])
	var cards: Array[MmCardDefinition] = Scenario.cycled([Scenario.free_seek("Seek", effect), Scenario.basic_land("Forest"), knight,
		Scenario.basic_land("Forest"), Scenario.basic_land("Plains")])
	var engine: MmEngine = Scenario.find_engine(Scenario.setup_with(cards, Scenario.cycled([])), func(running: MmEngine) -> bool:
		if not Scenario.ready_in_main(running, 1, 1, "Seek") or Scenario.card_in_hand(running, running.hero(), "Knight") == -1:
			return false
		for permanent: MmGameObject in running.game_state().battlefield.objects():
			if permanent.controller_id == running.hero().id and running.game_state().characteristics_of(permanent).name != "Forest":
				return false
		return true)
	assert_not_null(engine)
	assert_eq(Scenario.cast_to_search(engine), "")
	return engine
