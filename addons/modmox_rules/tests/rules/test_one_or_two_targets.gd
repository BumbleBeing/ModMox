extends GutTest
## "One or two target [things]" (CR 115.1d, 601.2c, engine ADR 0014's third addendum): an
## "up to two" that must choose at least one, so it keeps a spell from being cast, and a
## trigger from going on the stack, with nothing to target. And "They each deal damage equal
## to their power" (CR 120): every creature it chose deals its own damage, all at once.
## A Clobber is Coordinated Clobbering as a sorcery costing {0}: "Tap one or two target
## untapped creatures you control. They each deal damage equal to their power to target
## creature an opponent controls."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")


func test_it_is_not_offered_without_an_untapped_creature_of_yours() -> void:
	var engine: MmEngine = _hero_main([], [_wurm()], [Scenario.free_clobber()])

	assert_false(Scenario.offers_cast(engine, _hand(engine, "Clobber")), "CR 601.2c: one is the least number of targets.")


func test_choosing_none_is_refused_and_one_is_taken() -> void:
	var engine: MmEngine = _hero_main([_bears()], [_wurm()], [Scenario.free_clobber()])

	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, _hand(engine, "Clobber"))), "")

	var choice: ChooseTargetsDecision = engine.pending_decision() as ChooseTargetsDecision
	assert_not_null(choice)
	if choice == null:
		return
	assert_eq([choice.least, choice.most], [1, 2])
	assert_ne(engine.submit([]), "", "One or two, never none.")
	assert_eq(engine.submit([0]), "")


func test_two_creatures_are_tapped_and_each_deals_damage_equal_to_its_power_at_once() -> void:
	var engine: MmEngine = _hero_main([_bears(), Scenario.creature("Giant", 3, 3)], [_wurm()], [Scenario.free_clobber()])
	var bears: int = _hero_permanent(engine, "Bears")
	var giant: int = _hero_permanent(engine, "Giant")
	var wurm: int = Scenario.permanent_named(engine, engine.villain().id, "Wurm")

	assert_eq(_clobber(engine, [bears, giant], wurm), "")

	assert_eq(engine.game_state().object(wurm).damage_marked, 5, "2 from the Bears and 3 from the Giant.")
	assert_true(engine.game_state().object(bears).is_tapped)
	assert_true(engine.game_state().object(giant).is_tapped)
	var batches: Array[int] = []
	for event: MmEvent in Scenario.events_of(engine, DamageEvent):
		var damage: DamageEvent = event as DamageEvent
		if damage.recipient.equals(MmReference.to_object(wurm)) and not batches.has(damage.batch):
			batches.append(damage.batch)
	assert_eq(batches.size(), 1, "CR 120: dealt at once, as one batch.")


func test_each_creature_deals_its_own_damage_with_its_own_abilities() -> void:
	# Deathtouch on the Viper's 1 destroys the Wurm (CR 702.2b); lifelink on the Bears' 2
	# gains 2, and nothing for the Viper's (CR 702.15b).
	var viper: MmCardDefinition = Scenario.creature("Viper", 1, 1, [DeathtouchAbility.new()])
	var bears: MmCardDefinition = Scenario.creature("Bears", 2, 2, [LifelinkAbility.new()])
	var engine: MmEngine = _hero_main([viper, bears], [_wurm()], [Scenario.free_clobber()])
	var life: int = engine.hero().life

	assert_eq(_clobber(engine, [_hero_permanent(engine, "Viper"), _hero_permanent(engine, "Bears")],
		Scenario.permanent_named(engine, engine.villain().id, "Wurm")), "")

	assert_eq(Scenario.permanents_named(engine, engine.villain().id, "Wurm").size(), 0)
	assert_eq(engine.hero().life, life + 2)


func test_a_creature_of_yours_that_left_is_neither_tapped_nor_deals_damage() -> void:
	var engine: MmEngine = _hero_main([_bears(), Scenario.creature("Giant", 3, 3)], [_wurm()],
		[Scenario.free_clobber(), Scenario.free_destroy("Kill")])
	var bears: int = _hero_permanent(engine, "Bears")
	var giant: int = _hero_permanent(engine, "Giant")
	var wurm: int = Scenario.permanent_named(engine, engine.villain().id, "Wurm")
	assert_eq(_cast_clobber(engine, [bears, giant], wurm), "")

	assert_eq(Scenario.cast(engine, _hand(engine, "Kill"), [MmReference.to_object(bears)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_true(engine.game_state().object(giant).is_tapped)
	assert_eq(engine.game_state().object(wurm).damage_marked, 3, "The Giant's damage alone.")


func test_with_the_opponents_creature_gone_yours_are_still_tapped() -> void:
	var engine: MmEngine = _hero_main([_bears()], [_wurm()], [Scenario.free_clobber(), Scenario.free_destroy("Kill")])
	var bears: int = _hero_permanent(engine, "Bears")
	var wurm: int = Scenario.permanent_named(engine, engine.villain().id, "Wurm")
	assert_eq(_cast_clobber(engine, [bears], wurm), "")

	assert_eq(Scenario.cast(engine, _hand(engine, "Kill"), [MmReference.to_object(wurm)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_true(engine.game_state().object(bears).is_tapped, "CR 608.2b: a legal target is still tapped.")
	assert_eq(Scenario.last_reason_into(engine, MmZone.Kind.GRAVEYARD), ZoneChangeEvent.Reason.RESOLVED)


func test_a_trigger_with_nothing_for_one_or_two_targets_is_removed() -> void:
	# CR 603.3d: unlike an "up to", it can't choose none, so it never goes on the stack.
	var requirement: TargetRequirement = Scenario.one_or_two_targets(Scenario.of_type(MmCardTypes.CardType.CREATURE))
	requirement.filter = Scenario.all_of([Scenario.of_type(MmCardTypes.CardType.CREATURE), Scenario.is_not(IsSourceFilter.new())])
	var rouser: MmCardDefinition = Scenario.creature("Rouser", 1, 1, [Scenario.triggered(Scenario.enters(IsSourceFilter.new()),
		[Scenario.tap(Scenario.targeted(0))], [requirement])])
	var engine: MmEngine = _hero_main([], [], [rouser])

	assert_eq(Scenario.cast(engine, _hand(engine, "Rouser")), "")
	assert_eq(Scenario.pass_priority(engine), "")
	assert_eq(Scenario.pass_priority(engine), "")

	assert_true(engine.pending_decision() is PriorityDecision, "Nothing is asked.")
	assert_eq(Scenario.stacked_abilities(engine).size(), 0)


## Casts the Hero's Clobber choosing [param yours], at [param theirs], and pays.
func _cast_clobber(engine: MmEngine, yours: Array[int], theirs: int) -> String:
	var chosen: Array[MmReference] = []
	for id: int in yours:
		chosen.append(MmReference.to_object(id))
	var error: String = engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, _hand(engine, "Clobber")))
	if error == "":
		error = Scenario.choose_targets(engine, chosen)
	if error == "":
		error = Scenario.choose_target(engine, MmReference.to_object(theirs))
	return error if error != "" else Scenario.auto_pay(engine)


## Casts the Hero's Clobber as _cast_clobber() does and lets it resolve.
func _clobber(engine: MmEngine, yours: Array[int], theirs: int) -> String:
	var error: String = _cast_clobber(engine, yours, theirs)
	return error if error != "" else Scenario.resolve_stack(engine)


## The Hero's first main phase of Game Turn 3, with [param hero_permanents] and
## [param villain_permanents] on the battlefield and [param hand] in the Hero's hand.
func _hero_main(hero_permanents: Array[MmCardDefinition], villain_permanents: Array[MmCardDefinition],
		hand: Array[MmCardDefinition]) -> MmEngine:
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hand, villain_permanents)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine


func _bears() -> MmCardDefinition:
	return Scenario.creature("Bears", 2, 2)


func _wurm() -> MmCardDefinition:
	return Scenario.creature("Wurm", 6, 6)


func _hand(engine: MmEngine, card_name: String) -> int:
	return Scenario.card_in_hand(engine, engine.hero(), card_name)


func _hero_permanent(engine: MmEngine, card_name: String) -> int:
	return Scenario.permanent_named(engine, engine.hero().id, card_name)
