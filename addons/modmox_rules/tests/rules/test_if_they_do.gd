extends GutTest
## "If they do", after "unless its controller pays", as Divert Disaster says: "Counter target
## spell unless its controller pays {2}. If they do, you create a Lander token." True once
## the controller of what would be countered paid to keep it (CR 118.12, 608.2c), which
## YouDidCondition, reading the latest "you may" of the spell's own controller, is not.
## Divert is an instant costing {0}, "Counter target spell unless its controller pays {1}. If
## they do, you create a 1/1 white Cat token."; a Mana Bird ({T}: Add {W}{W}{W}) pays it.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")


func test_when_they_pay_their_spell_resolves_and_you_create_the_token() -> void:
	var engine: MmEngine = _divert_main([Scenario.free_divert()])
	_divert(engine, "Divert", _zap_villain(engine))
	assert_eq(Scenario.pass_to_pay_or_not(engine), "")

	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.YES), "")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.villain().life, 19, "Paid for, so the Zap resolved.")
	assert_eq(Scenario.tokens_on_battlefield(engine).size(), 1, "They did, so the Cat is made.")


func test_when_they_decline_it_is_countered_and_no_token_is_created() -> void:
	var engine: MmEngine = _divert_main([Scenario.free_divert()])
	_divert(engine, "Divert", _zap_villain(engine))
	assert_eq(Scenario.pass_to_pay_or_not(engine), "")

	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.NO), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.villain().life, 20, "Countered, so the Zap never resolved.")
	assert_eq(Scenario.tokens_on_battlefield(engine).size(), 0)


func test_one_who_cannot_pay_is_not_asked_and_no_token_is_created() -> void:
	var engine: MmEngine = _divert_main([Scenario.free_divert("Big Divert", 4)])

	_divert(engine, "Big Divert", _zap_villain(engine))
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.villain().life, 20, "CR 118.3: three mana can't pay {4}, so it is countered.")
	assert_eq(Scenario.tokens_on_battlefield(engine).size(), 0, "They never paid.")


func test_a_you_may_of_your_own_is_not_their_payment() -> void:
	# A "you may" answered yes before the counter is no payment of theirs.
	var countered: CounterEffect = Scenario.counter(Scenario.targeted(0))
	countered.unless_paid = Scenario.mana_cost(1)
	var mine: MmCardDefinition = Scenario.instant("Own Divert", Scenario.mana_cost(0), [Scenario.target_spell()],
		[Scenario.may(Scenario.gain_life(1, Scenario.you())), countered,
			Scenario.if_then(TheyDidCondition.new(), Scenario.create_tokens(Scenario.cat()))])
	var engine: MmEngine = _divert_main([mine])
	_divert(engine, "Own Divert", _zap_villain(engine))
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")
	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.YES), "")
	assert_eq(Scenario.pass_to_pay_or_not(engine), "")

	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.NO), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.tokens_on_battlefield(engine).size(), 0)


func test_after_an_instead_effect_it_reads_the_payment_of_the_effect_that_happened() -> void:
	# Lofty Denial's counter, with "If they do" after it.
	var for_one: CounterEffect = Scenario.counter(Scenario.targeted(0))
	for_one.unless_paid = Scenario.mana_cost(1)
	var for_two: CounterEffect = Scenario.counter(Scenario.targeted(0))
	for_two.unless_paid = Scenario.mana_cost(2)
	var lofty: MmCardDefinition = Scenario.instant("Lofty Divert", Scenario.mana_cost(0), [Scenario.target_spell()],
		[Scenario.instead(LifeAtLeastStartingCondition.new(), for_one, for_two),
			Scenario.if_then(TheyDidCondition.new(), Scenario.create_tokens(Scenario.cat()))])
	var engine: MmEngine = _divert_main([lofty])
	_divert(engine, "Lofty Divert", _zap_villain(engine))
	assert_eq(Scenario.pass_to_pay_or_not(engine), "")

	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.YES), "")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.tokens_on_battlefield(engine).size(), 1)


## The Hero in their main phase of Game Turn 3 with a Mana Bird on the battlefield, holding
## a Zap ("deals 1 damage to any target", costing {0}) and [param counters].
func _divert_main(counters: Array[MmCardDefinition]) -> MmEngine:
	var birds: Array[MmCardDefinition] = [Scenario.mana_bird()]
	var hand: Array[MmCardDefinition] = [Scenario.free_shock("Zap", 1)]
	hand.append_array(counters)
	var none: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.permanents_ready_with(Scenario.combat_setup(birds, none, hand), birds, none, hand,
		none, 3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine


## Casts the Hero's Zap at the Villain, and returns the spell.
func _zap_villain(engine: MmEngine) -> int:
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Zap"),
		[MmReference.to_player(engine.villain().id)]), "")
	return Scenario.stack_ids(engine)[0]


## Casts the Hero's [param card_name] at [param spell_id].
func _divert(engine: MmEngine, card_name: String, spell_id: int) -> void:
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), card_name),
		[MmReference.to_object(spell_id)]), "")
