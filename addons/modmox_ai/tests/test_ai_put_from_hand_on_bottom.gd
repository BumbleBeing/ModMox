extends GutTest
## The Agent and a "you may" whose cost puts a card from its hand on the bottom of its library
## (PutFromHandOnBottomCost, engine ADR 0088's tenth addendum), as Fire Prophecy's "You may
## put a card from your hand on the bottom of your library. If you do, draw a card.": a FULL
## Agent weighs the yes by simulation, as it weighs a discard said yes to, and the card is
## chosen as a discard's is, in both modes: the spell it is furthest from casting first while
## it is short of lands, and otherwise a land it has to spare. Sift is an instant costing {0}
## with that "you may" alone; Rock an instant costing {7}.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const AiScenario := preload("res://addons/modmox_ai/tests/support/ai_scenario.gd")
const Choice := ChooseYesOrNoDecision.Choice


func test_a_cheap_agent_puts_on_the_bottom_the_spell_it_is_furthest_from_casting() -> void:
	var engine: MmEngine = _sift_main()
	var agent: AiAgent = AiAgent.new(null, AiAgent.Mode.CHEAP)
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Sift")), "")
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")

	var answer: int = AiScenario.ask(engine, agent)

	assert_eq(answer, Choice.YES, "It harms nothing of its own and reaches nothing of theirs.")
	assert_eq(engine.submit(answer), "")
	var asked: ChooseObjectDecision = engine.pending_decision() as ChooseObjectDecision
	assert_not_null(asked, "Which card is asked once yes is said.")
	var chosen: int = AiScenario.ask(engine, agent)
	assert_eq(_name_of(engine, asked.candidates[chosen].id), "Rock")
	assert_eq(agent.explain(), AiAgent.Reason.LAND_COUNT)
	assert_eq(engine.submit(chosen), "")


func test_with_lands_to_spare_it_puts_a_land_on_the_bottom_before_its_costliest_spell() -> void:
	# Six Mountains on the battlefield: a Mountain in hand is one more than it needs.
	var engine: MmEngine = _sift_main([Scenario.basic_land("Mountain"), Scenario.free_land_fetch()])
	assert_eq(Scenario.fetch_lands(engine, ["Mountain", "Mountain", "Mountain", "Mountain", "Mountain", "Mountain"]), "")
	var agent: AiAgent = AiAgent.new(null, AiAgent.Mode.CHEAP)
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Sift")), "")
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")
	assert_eq(engine.submit(Choice.YES), "")
	var asked: ChooseObjectDecision = engine.pending_decision() as ChooseObjectDecision
	assert_not_null(asked)

	var chosen: int = AiScenario.ask(engine, agent)

	assert_eq(_name_of(engine, asked.candidates[chosen].id), "Mountain")


func test_a_full_agent_chooses_the_card_as_a_cheap_one_does() -> void:
	var engine: MmEngine = _sift_main()
	var agent: AiAgent = AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy())
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Sift")), "")
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")
	assert_eq(engine.submit(Choice.YES), "")
	var asked: ChooseObjectDecision = engine.pending_decision() as ChooseObjectDecision

	var chosen: int = AiScenario.ask(engine, agent)

	assert_eq(_name_of(engine, asked.candidates[chosen].id), "Rock")
	assert_eq(agent.explain(), AiAgent.Reason.LAND_COUNT, "Chosen as a discard is, without simulating.")


func test_a_full_agent_answers_the_yes_by_simulation() -> void:
	var engine: MmEngine = _sift_main()
	var agent: AiAgent = AiAgent.new(null, AiAgent.Mode.FULL, AiDifficulty.easy())
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Sift")), "")
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")

	AiScenario.ask(engine, agent)

	assert_eq(agent.explain(), AiAgent.Reason.BEST_SCORE)
	assert_true(agent.explain_detail().contains(":"), "Both answers were simulated: %s" % agent.explain_detail())


## The Hero's precombat main phase on Game Turn 3, holding a Sift, a Bear, a Rock and
## [param extras].
func _sift_main(extras: Array[MmCardDefinition] = []) -> MmEngine:
	var sift: MmCardDefinition = Scenario.instant("Sift", Scenario.mana_cost(0), [],
		[Scenario.may_pay(Scenario.put_from_hand_on_bottom(), Scenario.draw_cards(1, Scenario.you()))])
	var rock: MmCardDefinition = Scenario.instant("Rock", Scenario.mana_cost(7), [], [Scenario.gain_life(1, Scenario.you())])
	var hand: Array[MmCardDefinition] = [sift, Scenario.creature("Bear", 2, 2), rock]
	hand.append_array(extras)
	var engine: MmEngine = AiScenario.ready_with([], [], hand)
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine


func _name_of(engine: MmEngine, object_id: int) -> String:
	return engine.game_state().characteristics_of(engine.game_state().object(object_id)).name
