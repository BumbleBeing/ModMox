extends GutTest
## ADR 0009: what a Card Definition has printed is worked out once in an encounter and kept,
## since a definition never changes there (conventions, hard rule 7). A card outside the
## battlefield that nothing changes is answered with the kept characteristics themselves,
## which cannot be changed. Whatever does change them works on a copy: the layers, a
## characteristic-defining ability (CR 604.3) and a card asked about as if cast bestowed.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const CardType := MmCardTypes.CardType
const PLUS := MmCounter.Kind.PLUS_ONE_PLUS_ONE


func test_a_card_in_hand_is_answered_with_the_same_characteristics_every_time() -> void:
	var engine: MmEngine = _hero_main([_bear()], [_bear()])
	var state: MmGameState = engine.game_state()
	var held: MmGameObject = state.object(Scenario.card_in_hand(engine, engine.hero(), "Bear"))

	var first: MmCharacteristics = state.characteristics_of(held)

	assert_same(state.characteristics_of(held), first, "Nothing is worked out again.")
	assert_eq([first.name, first.power, first.toughness], ["Bear", 2, 2])


func test_the_kept_characteristics_cannot_be_changed() -> void:
	var engine: MmEngine = _hero_main([_bear()], [_bear()])
	var state: MmGameState = engine.game_state()
	var held: MmGameObject = state.object(Scenario.card_in_hand(engine, engine.hero(), "Bear"))

	var kept: MmCharacteristics = state.characteristics_of(held)

	assert_true(kept.card_types.is_read_only(), "Its card types.")
	assert_true(kept.supertypes.is_read_only(), "Its supertypes.")
	assert_true(kept.subtypes.is_read_only(), "Its subtypes.")
	assert_true(kept.colors.is_read_only(), "Its colors.")
	assert_true(kept.abilities.is_read_only(), "Its abilities.")


func test_a_copy_of_the_game_starts_with_what_was_worked_out() -> void:
	var engine: MmEngine = _hero_main([_bear()], [_bear()])
	var held_id: int = Scenario.card_in_hand(engine, engine.hero(), "Bear")
	var kept: MmCharacteristics = Scenario.now(engine, held_id)

	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1), true)

	assert_same(Scenario.now(copy, held_id), kept, "The copy holds the same card, with nothing to work out.")


func test_an_effect_and_a_counter_on_a_permanent_change_nothing_its_card_has_printed() -> void:
	# The layers work on a copy: the card back in hand has the definition the permanent had.
	var engine: MmEngine = _hero_main([_bear()], [Scenario.pump_spell("Pump", 3, 3), Scenario.free_counters("Bless", PLUS, 1), _recall()])
	var state: MmGameState = engine.game_state()
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	var card_id: int = state.object(bear).card_id
	Scenario.cast_and_resolve(engine, "Pump", [MmReference.to_object(bear)])
	Scenario.cast_and_resolve(engine, "Bless", [MmReference.to_object(bear)])
	assert_eq(Scenario.pt(engine, bear), [6, 6])

	Scenario.cast_and_resolve(engine, "Recall", [MmReference.to_object(bear)])

	var back: MmGameObject = _held_card(engine, card_id)
	assert_not_null(back, "The Bear is back in hand, a new object.")
	var printed: MmCharacteristics = engine.game_state().characteristics_of(back)
	assert_eq([printed.power, printed.toughness, printed.base_power, printed.base_toughness], [2, 2, 2, 2])


func test_a_defining_ability_is_worked_out_at_every_query_outside_the_battlefield() -> void:
	# CR 604.3: it works in every zone, so a card in hand counts what is there right now.
	var engine: MmEngine = _hero_main([_bear()], [_strider(), _bear()])
	var strider: int = Scenario.card_in_hand(engine, engine.hero(), "Strider")
	assert_eq(Scenario.pt(engine, strider), [1, 3])

	Scenario.cast_and_resolve(engine, "Bear")

	assert_eq(Scenario.pt(engine, strider), [2, 3], "A second creature, counted at once.")
	assert_true(Scenario.now(engine, strider).is_power_variable)


func test_asking_what_a_card_would_be_bestowed_leaves_its_own_characteristics_alone() -> void:
	# CR 702.103b: bestowed, it is an Aura and no creature; the card in hand is as printed.
	var engine: MmEngine = _hero_main([_bear()], [Scenario.naiad()])
	var state: MmGameState = engine.game_state()
	var held: MmGameObject = state.object(Scenario.card_in_hand(engine, engine.hero(), "Naiad"))

	var bestowed: MmCharacteristics = BestowRules.as_bestowed(state, held)

	assert_false(bestowed.has_card_type(CardType.CREATURE))
	assert_true(bestowed.has_subtype(AttachmentRules.AURA))
	assert_true(state.characteristics_of(held).has_card_type(CardType.CREATURE))
	assert_false(state.characteristics_of(held).has_subtype(AttachmentRules.AURA))


func test_a_copy_of_characteristics_has_every_field_and_lists_of_its_own() -> void:
	var original: MmCharacteristics = MmCharacteristics.new()
	original.name = "Everything"
	original.card_types = [CardType.CREATURE]
	original.supertypes = [MmCardTypes.Supertype.LEGENDARY]
	original.subtypes = ["Cat"]
	original.is_every_creature_type = true
	original.chosen_x = 2
	original.mana_cost = Scenario.mana_cost(3)
	original.colors = [MmCardTypes.CardColor.GREEN]
	original.base_power = 1
	original.base_toughness = 2
	original.power = 3
	original.toughness = 4
	original.is_power_variable = true
	original.is_toughness_variable = true
	original.abilities = [HasteAbility.new()]
	original.adventure = MmCharacteristics.new()
	var untouched: MmCharacteristics = MmCharacteristics.new()

	var copy: MmCharacteristics = original.copy()

	for property: Dictionary in original.get_property_list():
		if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var field: String = property["name"]
			# A field this test leaves as it starts could be forgotten by copy() unnoticed.
			assert_ne(original.get(field), untouched.get(field), "This test sets \"%s\"." % field)
			assert_eq(copy.get(field), original.get(field), "The copy's \"%s\"." % field)
	copy.card_types.append(CardType.ARTIFACT)
	copy.supertypes.clear()
	copy.subtypes.append("Dog")
	copy.colors.clear()
	copy.abilities.clear()
	assert_eq(original.card_types, [CardType.CREATURE] as Array[CardType], "Changing the copy's lists leaves these.")
	assert_eq(original.supertypes.size(), 1)
	assert_eq(original.subtypes, ["Cat"] as Array[String])
	assert_eq(original.colors.size(), 1)
	assert_eq(original.abilities.size(), 1)


func _hero_main(hero_permanents: Array[MmCardDefinition], hand: Array[MmCardDefinition]) -> MmEngine:
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hand)
	assert_not_null(engine, "No seed gave the permanents and the hand.")
	return engine


## The card with Card Identity [param card_id] in the Hero's hand, or null.
func _held_card(engine: MmEngine, card_id: int) -> MmGameObject:
	for card: MmGameObject in engine.hero().hand.objects():
		if card.card_id == card_id:
			return card
	return null


func _bear() -> MmCardDefinition:
	return Scenario.creature("Bear", 2, 2)


## */3: "This creature's power is equal to the number of creatures you control."
func _strider() -> MmCardDefinition:
	var defining: CharacteristicDefiningAbility = CharacteristicDefiningAbility.new()
	defining.power = Scenario.count_yours(Scenario.of_type(CardType.CREATURE))
	return Scenario.creature("Strider", 0, 3, [defining])


## An instant costing {0}: "Return target creature to its owner's hand."
func _recall() -> MmCardDefinition:
	return Scenario.instant("Recall", Scenario.mana_cost(0), [Scenario.target(Scenario.of_type(CardType.CREATURE))],
		[Scenario.return_to_hand(Scenario.targeted(0))])
