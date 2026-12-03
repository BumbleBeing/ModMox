extends GutTest
## "If that spell is countered this way, exile it instead of putting it into its owner's
## graveyard", as No More Lies says after "Counter target spell unless its controller pays
## {3}." (CR 701.6a, 614.1a, engine ADR 0062's addendum): the countered card goes from the
## stack to exile. Paid for, nothing is countered and nothing is exiled. Lies is an instant
## costing {0}, "Counter target spell unless its controller pays {1}. If that spell is
## countered this way, exile it instead of putting it into its owner's graveyard."; Big Lies
## asks {4}. A Mana Bird ({T}: Add {W}{W}{W}) pays.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")


func test_when_they_decline_the_spell_is_exiled() -> void:
	var engine: MmEngine = _lies_main([_lies("Lies", 1)])
	var zap: int = _zap_villain(engine)
	_lies_at(engine, "Lies", zap)
	assert_eq(Scenario.pass_to_pay_or_not(engine), "")

	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.NO), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.villain().life, 20, "Countered, so the Zap never resolved.")
	assert_eq(Scenario.names(engine, engine.game_state().exile), ["Zap"])
	assert_false(Scenario.names(engine, engine.hero().graveyard).has("Zap"))
	var countered: Array[ZoneChangeEvent] = Scenario.moves_with(engine, ZoneChangeEvent.Reason.COUNTER)
	assert_eq(countered.size(), 1)
	assert_eq(countered[0].to_zone_kind, MmZone.Kind.EXILE)


func test_when_they_pay_their_spell_resolves_and_nothing_is_exiled() -> void:
	var engine: MmEngine = _lies_main([_lies("Lies", 1)])
	_lies_at(engine, "Lies", _zap_villain(engine))
	assert_eq(Scenario.pass_to_pay_or_not(engine), "")

	assert_eq(engine.submit(ChooseYesOrNoDecision.Choice.YES), "")
	assert_eq(Scenario.auto_pay(engine), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.villain().life, 19)
	assert_eq(Scenario.names(engine, engine.game_state().exile), [])
	assert_true(Scenario.names(engine, engine.hero().graveyard).has("Zap"), "It resolved, so it went to the graveyard.")


func test_one_who_cannot_pay_is_not_asked_and_the_spell_is_exiled() -> void:
	var engine: MmEngine = _lies_main([_lies("Big Lies", 4)])

	_lies_at(engine, "Big Lies", _zap_villain(engine))
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.names(engine, engine.game_state().exile), ["Zap"], "CR 118.3: three mana can't pay {4}.")


## An instant costing {0}: "Counter target spell unless its controller pays {[param unless]}.
## If that spell is countered this way, exile it instead of putting it into its owner's
## graveyard."
func _lies(card_name: String, unless: int) -> MmCardDefinition:
	var countered: CounterEffect = Scenario.counter(Scenario.targeted(0))
	countered.unless_paid = Scenario.mana_cost(unless)
	countered.is_exiled_instead = true
	return Scenario.instant(card_name, Scenario.mana_cost(0), [Scenario.target_spell()], [countered])


## The Hero in their main phase of Game Turn 3 with a Mana Bird on the battlefield, holding
## a Zap ("deals 1 damage to any target", costing {0}) and [param counters].
func _lies_main(counters: Array[MmCardDefinition]) -> MmEngine:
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
func _lies_at(engine: MmEngine, card_name: String, spell_id: int) -> void:
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), card_name),
		[MmReference.to_object(spell_id)]), "")
