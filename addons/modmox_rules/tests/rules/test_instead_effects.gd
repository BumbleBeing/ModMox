extends GutTest
## "[Effect]. If [condition], [other effect] instead." (CR 608.2c): an effect replaced by
## another when a condition holds, checked as the effect begins on resolution. Unlike an
## intervening "if" (CR 603.4), it never stops anything from triggering or resolving.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")


func test_with_the_condition_true_only_the_instead_effect_happens() -> void:
	var engine: MmEngine = _hero_main()

	assert_eq(Scenario.cast_and_resolve(engine, "Comeback"), "")

	assert_eq(engine.hero().life, 25, "5 instead of 1, not as well as.")


func test_with_the_condition_false_the_usual_effect_happens() -> void:
	var engine: MmEngine = _hero_main()
	Scenario.cast_and_resolve(engine, "Shock", [MmReference.to_player(engine.hero().id)])

	assert_eq(Scenario.cast_and_resolve(engine, "Comeback"), "")

	assert_eq(engine.hero().life, 19, "18, then 1 life.")


func test_the_condition_is_checked_as_it_resolves_not_as_it_triggers() -> void:
	var engine: MmEngine = _hero_main()
	Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Greeter"))
	Scenario.pass_priority(engine)
	Scenario.pass_priority(engine)
	assert_eq(Scenario.stacked_abilities(engine).size(), 1, "The Greeter's trigger is waiting, at 20 life.")

	Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Shock"), [MmReference.to_player(engine.hero().id)])
	Scenario.resolve_stack(engine)

	assert_eq(engine.hero().life, 19, "CR 608.2c: at 18 as it resolved, so 1 life, and it still resolved.")


func test_its_targets_are_its_effects_targets() -> void:
	var to_target: InsteadEffect = Scenario.instead(LifeAtLeastStartingCondition.new(),
		Scenario.gain_life(1, Scenario.you()), Scenario.deal_damage(1, Scenario.targeted(0)))
	var to_you: InsteadEffect = Scenario.instead(LifeAtLeastStartingCondition.new(),
		Scenario.gain_life(1, Scenario.you()), Scenario.gain_life(5, Scenario.you()))

	assert_true(to_target.has_targets(), "Either effect's target counts.")
	assert_false(to_you.has_targets())


func test_the_usual_effect_asks_its_own_decision_while_the_condition_is_false() -> void:
	# Lofty Denial's "Counter target spell unless its controller pays {1}."
	var engine: MmEngine = _denial_main()
	Scenario.cast_and_resolve(engine, "Shock", [MmReference.to_player(engine.hero().id)])
	_deny(engine, _zap_villain(engine))

	assert_eq(Scenario.pass_to_pay_or_not(engine), "")

	var asked: ChooseYesOrNoDecision = engine.pending_decision() as ChooseYesOrNoDecision
	assert_eq(asked.player_id, engine.hero().id, "The countered spell's controller answers.")
	assert_eq(asked.cost.generic, 1)


func test_the_instead_effect_asks_its_own_decision_while_the_condition_holds() -> void:
	# Lofty Denial's "If you control a creature with flying, counter that spell unless its
	# controller pays {4} instead."
	var engine: MmEngine = _denial_main()
	_deny(engine, _zap_villain(engine))

	assert_eq(Scenario.pass_to_pay_or_not(engine), "")

	assert_eq((engine.pending_decision() as ChooseYesOrNoDecision).cost.generic, 2)


func test_paying_what_the_picked_effect_asks_keeps_the_spell() -> void:
	var engine: MmEngine = _denial_main()
	_deny(engine, _zap_villain(engine))
	assert_eq(Scenario.pass_to_pay_or_not(engine), "")

	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.YES), "")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.villain().life, 19, "Paid for, so the Zap resolved.")


func test_declining_what_the_picked_effect_asks_counters_the_spell() -> void:
	var engine: MmEngine = _denial_main()
	_deny(engine, _zap_villain(engine))
	assert_eq(Scenario.pass_to_pay_or_not(engine), "")

	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.NO), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.villain().life, 20, "Countered, so the Zap never resolved.")

## The Hero in their first main phase holding free instants: Comeback ("You gain 1 life.
## If your life total is greater than or equal to your starting life total, you gain 5
## life instead."), Shock, and a Greeter whose enters trigger is a Comeback.
func _hero_main() -> MmEngine:
	var comeback: InsteadEffect = Scenario.instead(LifeAtLeastStartingCondition.new(),
		Scenario.gain_life(1, Scenario.you()), Scenario.gain_life(5, Scenario.you()))
	var greeter: MmCardDefinition = Scenario.creature("Greeter", 1, 1,
		[Scenario.triggered(Scenario.enters(IsSourceFilter.new()), [comeback])])
	var cards: Array[MmCardDefinition] = Scenario.cycled([Scenario.instant("Comeback", Scenario.mana_cost(0), [], [comeback]),
		Scenario.free_shock("Shock", 2), greeter])
	var engine: MmEngine = Scenario.find_engine(Scenario.setup_with(cards, Scenario.cycled([])), func(running: MmEngine) -> bool:
		if not Scenario.ready_in_main(running, 1, 0, "Comeback"):
			return false
		var held: Array[String] = Scenario.names(running, running.hero().hand)
		return held.has("Shock") and held.has("Greeter"))
	assert_not_null(engine)
	return engine


## The Hero in their main phase of Game Turn 3 with a Mana Bird ({T}: Add {W}{W}{W}) on the
## battlefield, holding a Zap, a Shock and a Denial, an instant costing {0} after Lofty
## Denial: "Counter target spell unless its controller pays {1}. If your life total is
## greater than or equal to your starting life total, counter it unless its controller pays
## {2} instead."
func _denial_main() -> MmEngine:
	var for_one: CounterEffect = Scenario.counter(Scenario.targeted(0))
	for_one.unless_paid = Scenario.mana_cost(1)
	var for_two: CounterEffect = Scenario.counter(Scenario.targeted(0))
	for_two.unless_paid = Scenario.mana_cost(2)
	var denial: MmCardDefinition = Scenario.instant("Denial", Scenario.mana_cost(0), [Scenario.target_spell()],
		[Scenario.instead(LifeAtLeastStartingCondition.new(), for_one, for_two)])
	var birds: Array[MmCardDefinition] = [Scenario.mana_bird()]
	var hand: Array[MmCardDefinition] = [denial, Scenario.free_shock("Zap", 1), Scenario.free_shock("Shock", 2)]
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


## Casts the Hero's Denial at [param spell_id].
func _deny(engine: MmEngine, spell_id: int) -> void:
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Denial"),
		[MmReference.to_object(spell_id)]), "")
