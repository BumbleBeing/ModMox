extends GutTest
## "If a permanent was returned this way" (CR 608.2c), as Nurturing Pixie says: "When this
## creature enters, return up to one target non-Faerie, nonland permanent you control to its
## owner's hand. If a permanent was returned this way, put a +1/+1 counter on this creature."
## A return remembers what it returned, as mill remembers what it milled (engine ADR 0080's
## sixth addendum), and the condition is true when something it remembers is in a hand now.
## Pixie is a 1/1 Faerie Rogue flier costing {0}.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const PLUS: MmCounter.Kind = MmCounter.Kind.PLUS_ONE_PLUS_ONE
const NO_CARDS: Array[MmCardDefinition] = []


func test_a_returned_permanent_puts_a_counter_on_the_pixie() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2)], [Scenario.pixie()])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var bears_held: int = _bears_in_hand(engine)

	_cast_pixie(engine, [MmReference.to_object(bear)])

	assert_eq(Scenario.permanent_named(engine, engine.hero().id, "Bear"), -1)
	assert_eq(_bears_in_hand(engine), bears_held + 1, "Back in its owner's hand.")
	assert_eq(Scenario.counters_on(engine, _pixie(engine), PLUS), 1)


func test_choosing_no_target_returns_nothing_and_puts_no_counter() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2)], [Scenario.pixie()])

	_cast_pixie(engine, [])

	assert_ne(Scenario.permanent_named(engine, engine.hero().id, "Bear"), -1)
	assert_eq(Scenario.counters_on(engine, _pixie(engine), PLUS), 0)


func test_a_target_gone_before_it_resolves_keeps_the_ability_from_resolving() -> void:
	# CR 608.2b: its one target illegal, the ability does nothing at all.
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2)], [Scenario.pixie(), Scenario.exile_spell("Exile")])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	assert_eq(Scenario.cast_and_resolve(engine, "Pixie"), "")
	assert_eq(Scenario.choose_targets(engine, [MmReference.to_object(bear)]), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Exile", [MmReference.to_object(bear)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.card_in_exile(engine, engine.hero(), "Bear"), -1, "Exiled, not returned.")
	assert_eq(Scenario.counters_on(engine, _pixie(engine), PLUS), 0)


func test_a_returned_token_counts_though_it_then_ceases_to_exist() -> void:
	var engine: MmEngine = _hero_main([], [Scenario.free_tokens("Cats", Scenario.cat()), Scenario.pixie()])
	assert_eq(Scenario.cast_and_resolve(engine, "Cats"), "")
	var cat: int = Scenario.tokens_on_battlefield(engine)[0]

	_cast_pixie(engine, [MmReference.to_object(cat)])

	assert_eq(Scenario.counters_on(engine, _pixie(engine), PLUS), 1, "It was returned, if only for a moment.")
	assert_eq(Scenario.tokens_on_battlefield(engine), [] as Array[int])
	for card: MmGameObject in engine.hero().hand.objects():
		assert_false(card.is_token, "CR 704.5d: a token in a hand ceases to exist.")


func test_cards_milled_by_the_same_spell_are_not_read_as_returned() -> void:
	# "Mill two cards. You may put a permanent card from among them into your hand. If a
	# permanent was returned this way, you gain 5 life.", answered no: the milled cards are
	# remembered too, but none is in a hand.
	var hope: MmCardDefinition = Scenario.sorcery("Hope", Scenario.mana_cost(0), [], [Scenario.mill(2),
		Scenario.may(Scenario.put_one_from_among_them(Scenario.permanent_card())),
		Scenario.if_then(Scenario.returned_this_way(), Scenario.gain_life(5, Scenario.you()))])
	var engine: MmEngine = _hero_main([], [hope])
	var life: int = engine.hero().life

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Hope")), "")
	assert_eq(Scenario.pass_priority(engine), "")
	assert_eq(Scenario.pass_priority(engine), "")
	var asked: ChooseYesOrNoDecision = engine.pending_decision() as ChooseYesOrNoDecision
	assert_not_null(asked, "Lands are permanent cards, so a milled one is there to put into the hand.")
	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.NO), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.hero().life, life)


func test_the_condition_is_false_where_nothing_was_returned() -> void:
	var engine: MmEngine = _hero_main([], [Scenario.pixie()])

	assert_false(Scenario.returned_this_way().is_true(engine.game_state(), MmEffectContext.new(engine.hero().id, 0)))


## Casts the Pixie, choosing [param chosen] for its trigger, and lets the stack resolve.
func _cast_pixie(engine: MmEngine, chosen: Array[MmReference]) -> void:
	assert_eq(Scenario.cast_and_resolve(engine, "Pixie"), "")
	assert_eq(Scenario.choose_targets(engine, chosen), "")
	assert_eq(Scenario.resolve_stack(engine), "")


## The Bears in the Hero's hand: the deck holds more than one.
func _bears_in_hand(engine: MmEngine) -> int:
	return Scenario.names(engine, engine.hero().hand).count("Bear")


func _pixie(engine: MmEngine) -> int:
	return Scenario.permanent_named(engine, engine.hero().id, "Pixie")


## The Hero in their main phase on Game Turn 3, with [param permanents] and holding
## [param hand].
func _hero_main(permanents: Array[MmCardDefinition], hand: Array[MmCardDefinition]) -> MmEngine:
	var engine: MmEngine = Scenario.hero_main(permanents, hand)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
