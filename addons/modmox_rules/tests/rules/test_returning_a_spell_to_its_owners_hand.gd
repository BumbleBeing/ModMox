extends GutTest
## "Return target spell to its owner's hand", as Spellscorn Coven's Take It Back says (CR
## 608.2b, engine ADR 0014's seventh addendum): a ReturnToHandEffect whose selection finds a
## spell on the stack puts its card into its owner's hand. The spell is not countered, so
## "can't be countered" doesn't stop it; a copy of a spell ceases to exist (CR 707.10a, 704.5e);
## a spell cast with flashback is exiled instead (CR 702.34a); an Adventure goes to the hand
## like any spell (CR 715.4 applies only as it resolves). Take is an instant costing {0} with
## those words; Shock, an instant costing {0} that deals 2 damage to any target, is what it
## returns.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const Reason := ZoneChangeEvent.Reason


func test_a_spell_returned_goes_to_its_owners_hand_and_does_nothing() -> void:
	var engine: MmEngine = _hero_main([], [_take(), Scenario.free_shock("Shock", 2)])
	var life: int = engine.villain().life
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Shock"), [MmReference.to_player(engine.villain().id)]), "")
	var shock: int = Scenario.stack_ids(engine)[0]
	var card: int = engine.game_state().object(shock).card_id

	assert_eq(_take_back(engine, shock), "")

	assert_eq(engine.villain().life, life, "It never resolved.")
	var returned: Array[ZoneChangeEvent] = Scenario.moves_with(engine, Reason.RETURN_TO_HAND)
	assert_eq(returned.size(), 1)
	assert_eq([returned[0].object_id, returned[0].from_zone_kind, returned[0].to_zone_kind], [shock, MmZone.Kind.STACK, MmZone.Kind.HAND])
	assert_true(_hand_holds_card(engine, card), "Its owner may cast it again.")
	assert_eq(Scenario.moves_with(engine, Reason.COUNTER).size(), 0, "Returned, not countered.")


func test_a_spell_that_cant_be_countered_is_returned_all_the_same() -> void:
	var stubborn: MmCardDefinition = Scenario.free_shock("Shock", 2)
	stubborn.abilities.append(CantBeCounteredAbility.new())
	var engine: MmEngine = _hero_main([], [_take(), stubborn])
	var life: int = engine.villain().life
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Shock"), [MmReference.to_player(engine.villain().id)]), "")
	var shock: int = Scenario.stack_ids(engine)[0]

	assert_eq(_take_back(engine, shock), "")

	assert_eq(engine.villain().life, life)
	assert_eq(Scenario.moves_with(engine, Reason.RETURN_TO_HAND).size(), 1)


func test_a_copy_of_a_spell_returned_ceases_to_exist() -> void:
	var engine: MmEngine = _hero_main([], [_take(), Scenario.free_shock("Shock", 2), Scenario.free_twin()])
	var life: int = engine.villain().life
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Shock"), [MmReference.to_player(engine.villain().id)]), "")
	var shock: int = Scenario.stack_ids(engine)[0]
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Twin"), [MmReference.to_object(shock)]), "")
	var twin: int = _top_of_stack(engine)
	assert_eq(Scenario.autoplay(engine, func(running: MmEngine) -> bool:
		return running.game_state().object(twin) == null and running.pending_decision() is PriorityDecision), "")
	var copy: int = _top_of_stack(engine)
	assert_true(engine.game_state().object(copy).is_copy)
	var hand: int = engine.hero().hand.size()

	assert_eq(_take_back(engine, copy), "")

	assert_eq(engine.villain().life, life - 2, "The Shock itself still resolved; its copy never did.")
	assert_eq(engine.hero().hand.size(), hand - 1, "The Take was cast, and the copy ceased to exist in the hand.")
	assert_eq(Scenario.events_of(engine, CopyCeasedEvent).size(), 1, "CR 704.5e.")
	for held: MmGameObject in engine.hero().hand.objects():
		assert_false(held.is_copy)


func test_a_spell_cast_with_flashback_is_exiled_instead() -> void:
	var echo: MmCardDefinition = Scenario.flashback_sorcery("Echo", [], [Scenario.gain_life(1, Scenario.you())],
		Scenario.flashback(Scenario.mana_cost(0)))
	var engine: MmEngine = _hero_main([], [_take(), echo])
	assert_eq(Scenario.cast_and_resolve(engine, "Echo"), "")
	var in_graveyard: int = Scenario.card_in_graveyard(engine, engine.hero(), "Echo")
	var card: int = engine.game_state().object(in_graveyard).card_id
	assert_eq(Scenario.cast(engine, in_graveyard), "")
	var spell: int = Scenario.stack_ids(engine)[0]
	assert_true(engine.game_state().object(spell).cast_with_flashback)

	assert_eq(_take_back(engine, spell), "")

	assert_false(_hand_holds_card(engine, card))
	assert_ne(Scenario.card_in_exile(engine, engine.hero(), "Echo"), -1, "CR 702.34a: anywhere it would go from the stack.")


func test_an_adventure_returned_goes_to_the_hand() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2)], [_take(), Scenario.adventurer()])
	var guide: int = Scenario.card_in_hand(engine, engine.hero(), "Guide")
	var card: int = engine.game_state().object(guide).card_id
	var index: int = Scenario.cast_index_as(engine.pending_decision() as PriorityDecision, guide, true)
	assert_eq(engine.submit(index), "")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(Scenario.permanent_named(engine, engine.hero().id, "Bear"))), "")
	assert_eq(Scenario.auto_pay(engine), "")
	var gift: int = Scenario.stack_ids(engine)[0]

	assert_eq(_take_back(engine, gift), "")

	assert_true(_hand_holds_card(engine, card), "CR 715.4 exiles it only as it resolves.")
	assert_eq(Scenario.card_in_exile(engine, engine.hero(), "Guide"), -1)


# --- Helpers ---------------------------------------------------------------------------


## An instant costing {0}: "Return target spell to its owner's hand."
func _take() -> MmCardDefinition:
	return Scenario.instant("Take", Scenario.mana_cost(0), [Scenario.target_spell()], [Scenario.return_to_hand(Scenario.targeted(0))])


## Casts a Take at [param spell] and resolves the stack.
func _take_back(engine: MmEngine, spell: int) -> String:
	var error: String = Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Take"), [MmReference.to_object(spell)])
	return error if error != "" else Scenario.resolve_stack(engine)


## Whether the Hero's hand holds the card of Card Identity [param card_id].
func _hand_holds_card(engine: MmEngine, card_id: int) -> bool:
	return engine.hero().hand.objects().any(func(held: MmGameObject) -> bool: return held.card_id == card_id)


## The object on top of the stack.
func _top_of_stack(engine: MmEngine) -> int:
	return (engine.game_state().stack.objects().back() as MmGameObject).id


func _hero_main(hero_permanents: Array[MmCardDefinition], hand: Array[MmCardDefinition]) -> MmEngine:
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hand)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
