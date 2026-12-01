extends GutTest
## "Any number of target [things]" (CR 115.1d, 601.2c), as Rabid Attack's "any number of
## target creatures you control": an "up to" with no number, choosing from none to every
## legal target, each a different object (CR 115.3), the effect applying to each one chosen
## (engine ADR 0014's second addendum). Rally is an instant costing {0} that puts a +1/+1
## counter on each of any number of target creatures you control.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const CardType := MmCardTypes.CardType
const PLUS: MmCounter.Kind = MmCounter.Kind.PLUS_ONE_PLUS_ONE


func test_the_choice_offers_every_legal_target_and_may_choose_them_all() -> void:
	var engine: MmEngine = _hero_main([_bears(), _bears("Lions"), _bears("Wolves")], [_bears("Ogre")], [Scenario.free_rally()])

	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, _hand(engine, "Rally"))), "")

	var choice: ChooseTargetsDecision = engine.pending_decision() as ChooseTargetsDecision
	assert_not_null(choice)
	assert_eq(choice.candidates.size(), 3, "Only creatures you control.")
	assert_eq(choice.most, 3, "As many as there are legal targets.")
	assert_eq(engine.submit([2, 0, 1]), "")


func test_each_chosen_creature_gets_the_effect() -> void:
	var engine: MmEngine = _hero_main([_bears(), _bears("Lions"), _bears("Wolves")], [], [Scenario.free_rally()])
	var chosen: Array[MmReference] = [_ref(_hero_permanent(engine, "Bears")), _ref(_hero_permanent(engine, "Lions")),
		_ref(_hero_permanent(engine, "Wolves"))]

	assert_eq(Scenario.cast_up_to(engine, _hand(engine, "Rally"), chosen), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	for creature: MmReference in chosen:
		assert_eq(Scenario.counters_on(engine, creature.id, PLUS), 1)


func test_a_creature_not_chosen_gets_nothing() -> void:
	var engine: MmEngine = _hero_main([_bears(), _bears("Lions")], [], [Scenario.free_rally()])
	var lions: int = _hero_permanent(engine, "Lions")

	assert_eq(Scenario.cast_up_to(engine, _hand(engine, "Rally"), [_ref(lions)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, lions, PLUS), 1)
	assert_eq(Scenario.counters_on(engine, _hero_permanent(engine, "Bears"), PLUS), 0)


func test_choosing_none_resolves_and_does_nothing() -> void:
	var engine: MmEngine = _hero_main([_bears()], [], [Scenario.free_rally()])

	assert_eq(Scenario.cast_up_to(engine, _hand(engine, "Rally"), []), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, _hero_permanent(engine, "Bears"), PLUS), 0)
	assert_eq(Scenario.last_reason_into(engine, MmZone.Kind.GRAVEYARD), ZoneChangeEvent.Reason.RESOLVED,
		"CR 608.2b: it is not targeting anything, so it is not kept from resolving.")


func test_it_can_be_cast_with_nothing_to_target() -> void:
	var engine: MmEngine = _hero_main([], [_bears("Ogre")], [Scenario.free_rally()])
	var rally: int = _hand(engine, "Rally")
	assert_true(Scenario.offers_cast(engine, rally), "CR 601.2c: none is a legal number of targets.")

	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, rally)), "")

	var choice: ChooseTargetsDecision = engine.pending_decision() as ChooseTargetsDecision
	assert_not_null(choice, "The caster confirms choosing none, as for any \"up to\".")
	assert_eq(choice.candidates.size(), 0)
	assert_eq(Scenario.choose_targets(engine, []), "")


func test_the_same_creature_cannot_be_chosen_twice() -> void:
	var engine: MmEngine = _hero_main([_bears(), _bears("Lions")], [], [Scenario.free_rally()])
	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, _hand(engine, "Rally"))), "")

	assert_ne(engine.submit([1, 1]), "", "CR 115.3: one word \"target\" can't choose the same object twice.")
	assert_ne(engine.submit([0, 1, 2]), "", "Not a candidate.")
	assert_eq(engine.submit([1, 0]), "")


func test_a_target_that_left_is_skipped_and_the_others_still_get_the_effect() -> void:
	var engine: MmEngine = _hero_main([_bears(), _bears("Lions"), _bears("Wolves")], [],
		[Scenario.free_rally(), Scenario.free_destroy("Kill")])
	var bears: int = _hero_permanent(engine, "Bears")
	var lions: int = _hero_permanent(engine, "Lions")
	var wolves: int = _hero_permanent(engine, "Wolves")
	assert_eq(Scenario.cast_up_to(engine, _hand(engine, "Rally"), [_ref(bears), _ref(lions), _ref(wolves)]), "")

	assert_eq(Scenario.cast(engine, _hand(engine, "Kill"), [_ref(lions)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, bears, PLUS), 1)
	assert_eq(Scenario.counters_on(engine, wolves, PLUS), 1)
	assert_eq(Scenario.last_reason_into(engine, MmZone.Kind.GRAVEYARD), ZoneChangeEvent.Reason.RESOLVED)


func test_a_requirement_after_it_finds_its_own_target() -> void:
	# Its places come before the next requirement's, however many it chose (ADR 0014).
	var rally_and_slay: MmCardDefinition = Scenario.instant("Rally and Slay", Scenario.mana_cost(0),
		[Scenario.any_number_of_targets(Scenario.creature_you_control()), Scenario.target(Scenario.of_type(CardType.CREATURE))],
		[Scenario.put_counters(PLUS, 1, Scenario.targeted(0)), Scenario.destroy(Scenario.targeted(1))])
	var engine: MmEngine = _hero_main([_bears(), _bears("Lions")], [_bears("Ogre")], [rally_and_slay])
	var bears: int = _hero_permanent(engine, "Bears")
	var lions: int = _hero_permanent(engine, "Lions")
	var ogre: int = Scenario.permanent_named(engine, engine.villain().id, "Ogre")
	assert_eq(engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, _hand(engine, "Rally and Slay"))), "")
	assert_eq(Scenario.choose_targets(engine, [_ref(bears), _ref(lions)]), "")
	assert_eq(Scenario.choose_target(engine, _ref(ogre)), "")
	assert_eq(Scenario.auto_pay(engine), "")

	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.counters_on(engine, bears, PLUS), 1)
	assert_eq(Scenario.counters_on(engine, lions, PLUS), 1)
	assert_ne(Scenario.card_in_graveyard(engine, engine.villain(), "Ogre"), -1)


## The Hero's first main phase of Game Turn 3, with [param hero_permanents] and
## [param villain_permanents] on the battlefield and [param hand] in the Hero's hand.
func _hero_main(hero_permanents: Array[MmCardDefinition], villain_permanents: Array[MmCardDefinition],
		hand: Array[MmCardDefinition]) -> MmEngine:
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hand, villain_permanents)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine


func _bears(card_name: String = "Bears") -> MmCardDefinition:
	return Scenario.creature(card_name, 2, 2)


func _hand(engine: MmEngine, card_name: String) -> int:
	return Scenario.card_in_hand(engine, engine.hero(), card_name)


func _hero_permanent(engine: MmEngine, card_name: String) -> int:
	return Scenario.permanent_named(engine, engine.hero().id, card_name)


func _ref(object_id: int) -> MmReference:
	return MmReference.to_object(object_id)
