extends GutTest
## "You may put a basic land card from your hand onto the battlefield", as Murasa Rootgrazer
## says (CR 305.4, engine ADR 0057's sixth addendum): a MayEffect holding a
## PutOntoBattlefieldEffect asks yes or no, then which card of the hand that matches. The
## card enters untapped under its owner's control, and it is no land played: the land drop
## is still there. Grazer is a 2/2 costing {0}: "{T}: You may put a basic land card from your
## hand onto the battlefield."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const YES: int = ChooseYesOrNoDecision.Choice.YES
const NO: int = ChooseYesOrNoDecision.Choice.NO


func test_yes_puts_the_land_chosen_onto_the_battlefield_and_leaves_the_land_drop() -> void:
	var engine: MmEngine = _hero_main([_grazer()], [Scenario.basic_land("Forest")])
	var forest: int = Scenario.card_in_hand(engine, engine.hero(), "Forest")
	var forest_card: int = engine.game_state().object(forest).card_id
	var played: int = engine.hero().lands_played_this_turn
	assert_eq(_activate_and_say(engine, YES), "")

	var choice: ChooseObjectDecision = engine.pending_decision() as ChooseObjectDecision
	assert_not_null(choice, "Which card.")
	assert_eq(choice.purpose, ChooseObjectDecision.Purpose.PUT_ONTO_BATTLEFIELD)
	assert_eq(engine.submit(_index_of(choice, forest)), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	var arrived: MmGameObject = _permanent_of_card(engine, forest_card)
	assert_not_null(arrived, "Onto the battlefield.")
	assert_eq(arrived.controller_id, engine.hero().id)
	assert_false(arrived.is_tapped)
	assert_eq(engine.hero().lands_played_this_turn, played, "CR 305.4: put, not played.")


func test_only_the_basic_land_cards_of_the_hand_are_offered() -> void:
	var grove: MmCardDefinition = Scenario.vanilla("Grove")
	grove.card_types = [MmCardTypes.CardType.LAND]
	var engine: MmEngine = _hero_main([_grazer()], [Scenario.basic_land("Forest"), grove, Scenario.creature("Bear", 2, 2)])
	var forest: int = Scenario.card_in_hand(engine, engine.hero(), "Forest")
	assert_eq(_activate_and_say(engine, YES), "")

	var choice: ChooseObjectDecision = engine.pending_decision() as ChooseObjectDecision
	assert_not_null(choice)
	for candidate: MmReference in choice.candidates:
		var card: MmGameObject = engine.game_state().object(candidate.id)
		assert_eq(card.zone(), engine.hero().hand)
		assert_true(card.definition.supertypes.has(MmCardTypes.Supertype.BASIC), "Not the Grove, nor the Bear.")
	assert_ne(_index_of(choice, forest), -1)


func test_no_puts_nothing_onto_the_battlefield() -> void:
	var engine: MmEngine = _hero_main([_grazer()], [Scenario.basic_land("Forest")])
	var hand: int = engine.hero().hand.size()

	assert_eq(_activate_and_say(engine, NO), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.hero().hand.size(), hand)


func test_with_no_basic_land_in_hand_yes_asks_nothing_more() -> void:
	var engine: MmEngine = _hero_main([_grazer()], [Scenario.creature("Bear", 2, 2)])
	var hand: int = engine.hero().hand.size()

	assert_eq(_activate_and_say(engine, YES), "")

	assert_false(engine.pending_decision() is ChooseObjectDecision)
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(engine.hero().hand.size(), hand)


func test_the_land_entering_triggers_what_watches_for_lands() -> void:
	var landfall: MmCardDefinition = Scenario.enchantment("Landfall",
		[Scenario.triggered(Scenario.enters(Scenario.of_type(MmCardTypes.CardType.LAND), MmTrigger.Whose.YOU),
			[Scenario.gain_life(1, Scenario.you())])])
	var engine: MmEngine = _hero_main([_grazer(), landfall], [Scenario.basic_land("Forest")])
	var forest: int = Scenario.card_in_hand(engine, engine.hero(), "Forest")
	var life: int = engine.hero().life
	assert_eq(_activate_and_say(engine, YES), "")

	assert_eq(engine.submit(_index_of(engine.pending_decision() as ChooseObjectDecision, forest)), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.hero().life, life + 1)


# --- Helpers ---------------------------------------------------------------------------


## A 2/2 costing {0}: "{T}: You may put a basic land card from your hand onto the
## battlefield."
func _grazer() -> MmCardDefinition:
	var put: PutOntoBattlefieldEffect = PutOntoBattlefieldEffect.new()
	put.filter = Scenario.basic_land_card()
	var may: MayEffect = MayEffect.new()
	may.effect = put
	var effects: Array[MmEffect] = [may]
	var costs: Array[MmCost] = [TapCost.new()]
	return Scenario.creature("Grazer", 2, 2, [Scenario.activated(Scenario.mana_cost(0), costs, effects)])


## Activates the Grazer's ability, lets it resolve to its "you may", and answers [param answer].
func _activate_and_say(engine: MmEngine, answer: int) -> String:
	var error: String = Scenario.activate(engine, Scenario.permanent_named(engine, engine.hero().id, "Grazer"))
	if error == "":
		error = Scenario.autoplay(engine, func(running: MmEngine) -> bool:
			return running.pending_decision() is ChooseYesOrNoDecision)
	return error if error != "" else engine.submit(answer)


func _index_of(choice: ChooseObjectDecision, object_id: int) -> int:
	for index: int in choice.candidates.size():
		if choice.candidates[index].id == object_id:
			return index
	return -1


func _permanent_of_card(engine: MmEngine, card_id: int) -> MmGameObject:
	for permanent: MmGameObject in engine.game_state().battlefield.objects():
		if permanent.card_id == card_id:
			return permanent
	return null


## The Hero in their main phase of Game Turn 3, with [param hero_permanents] cast on Game
## Turn 1 and [param hand] in hand.
func _hero_main(hero_permanents: Array[MmCardDefinition], hand: Array[MmCardDefinition]) -> MmEngine:
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hand)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
