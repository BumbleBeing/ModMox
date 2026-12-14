extends GutTest
## "Put a card from your hand on the bottom of your library" as the cost a "you may" says yes
## to (PutFromHandOnBottomCost, CR 118.3, engine ADR 0088's tenth addendum), as Fire
## Prophecy's "You may put a card from your hand on the bottom of your library. If you do, draw
## a card." Yes asks which card of the hand, a ChooseObjectDecision whose purpose is
## PUT_ON_BOTTOM, only when there is a choice; the card goes under every card of its owner's
## library as a new object (ADR 0008), known to its owner alone, and then a card is drawn.
## With an empty hand nothing is asked and nothing is drawn. Prophecy is an instant costing
## {0}, "Prophecy deals 3 damage to target creature. You may put a card from your hand on the
## bottom of your library. If you do, draw a card."; Wall a 0/5 the Villain controls; Rock an
## instant costing {7}; Purge an instant costing {0}, "Discard ten cards"; Tome an instant
## costing {0}, "Draw a card".

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Choice := ChooseYesOrNoDecision.Choice
const NO_CARDS: Array[MmCardDefinition] = []


func test_yes_asks_which_card_of_the_hand_for_the_spell_resolving() -> void:
	var engine: MmEngine = _prophecy_main()
	assert_eq(_cast_prophecy(engine), "")
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")
	var prophecy: int = (engine.pending_decision() as ChooseYesOrNoDecision).stack_object_id
	var hand: Array[int] = engine.hero().hand.object_ids()
	hand.sort()
	assert_gt(hand.size(), 1, "A choice of which card.")

	assert_eq(engine.submit(Choice.YES), "")

	var asked: ChooseObjectDecision = engine.pending_decision() as ChooseObjectDecision
	assert_not_null(asked, "Yes asks which card.")
	assert_eq(asked.purpose, ChooseObjectDecision.Purpose.PUT_ON_BOTTOM)
	assert_eq(asked.player_id, engine.hero().id)
	assert_eq(asked.choice_index, ChooseObjectDecision.NO_CHOICE_INDEX)
	assert_eq(asked.stack_object_id, prophecy, "Asked for the spell resolving.")
	assert_eq(_ids_of(asked.candidates), hand, "Any card of the hand, in ID order.")


func test_the_card_chosen_goes_to_the_bottom_of_its_owners_library_and_a_card_is_drawn() -> void:
	var engine: MmEngine = _prophecy_main()
	assert_eq(_cast_prophecy(engine), "")
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")
	var hand: int = engine.hero().hand.size()
	var library: int = engine.hero().library.size()
	assert_eq(engine.submit(Choice.YES), "")
	var chosen: int = (engine.pending_decision() as ChooseObjectDecision).candidates[1].id
	var chosen_name: String = _name_of(engine, chosen)

	assert_eq(engine.submit(1), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_false(engine.hero().hand.object_ids().has(chosen), "It left the hand.")
	var bottom: MmGameObject = engine.hero().library.objects().back()
	assert_eq(_name_of(engine, bottom.id), chosen_name, "Under every other card.")
	assert_ne(bottom.id, chosen, "ADR 0008: a new object there.")
	assert_eq(_reasons_into_library(engine), [ZoneChangeEvent.Reason.PUT_ON_BOTTOM] as Array[ZoneChangeEvent.Reason])
	assert_eq(engine.hero().hand.size(), hand, "One put on the bottom, one drawn.")
	assert_eq(engine.hero().library.size(), library)
	assert_eq(Scenario.damage_on(engine, _wall(engine)), 3)


func test_the_card_on_the_bottom_is_known_to_its_owner_alone() -> void:
	var engine: MmEngine = _prophecy_main()
	assert_eq(_cast_prophecy(engine), "")
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")
	assert_eq(engine.submit(Choice.YES), "")

	assert_eq(engine.submit(0), "")

	var hero: MmPlayer = engine.hero()
	var bottom: MmGameObject = hero.library.objects().back()
	assert_true(bottom.is_known_to(hero.id))
	assert_false(bottom.is_known_to(engine.villain().id))
	var mine: Array = engine.view_for(hero).libraries[hero.id]
	var theirs: Array = engine.view_for(engine.villain()).libraries[hero.id]
	assert_eq((mine.back() as MmObjectView).id, bottom.id, "Its owner sees it at the bottom.")
	assert_null(theirs.back(), "CR 401.2: hidden from the other player.")


func test_no_puts_nothing_on_the_bottom_and_draws_nothing() -> void:
	var engine: MmEngine = _prophecy_main()
	assert_eq(_cast_prophecy(engine), "")
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")
	var hand: Array[int] = engine.hero().hand.object_ids()
	var library: int = engine.hero().library.size()

	assert_eq(engine.submit(Choice.NO), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.hero().hand.object_ids(), hand)
	assert_eq(engine.hero().library.size(), library)
	assert_eq(Scenario.damage_on(engine, _wall(engine)), 3, "The damage is dealt either way.")


func test_with_no_card_in_hand_nothing_is_asked_and_nothing_is_drawn() -> void:
	# The Purge empties the hand in answer to the Prophecy.
	var engine: MmEngine = _prophecy_main([_purge()])
	assert_eq(_cast_prophecy(engine), "")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Purge")), "")
	var library: int = engine.hero().library.size()

	while not Scenario.stack_ids(engine).is_empty():
		assert_false(engine.pending_decision() is ChooseYesOrNoDecision, "CR 118.3: nothing to put on the bottom, so nothing is asked.")
		assert_eq(engine.submit(Scenario.default_answer(engine.pending_decision())), "")

	assert_eq(engine.hero().hand.size(), 0, "No card put on the bottom, so no card drawn.")
	assert_eq(engine.hero().library.size(), library)
	assert_eq(Scenario.damage_on(engine, _wall(engine)), 3)


func test_the_one_card_in_hand_goes_to_the_bottom_without_a_question() -> void:
	# The Purge empties the hand and then the Tome draws one card, all in answer to the
	# Prophecy, so the hand holds one card as it resolves.
	var engine: MmEngine = _prophecy_main([_purge(), _tome()])
	assert_eq(_cast_prophecy(engine), "")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Tome")), "")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Purge")), "")
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")
	assert_eq(engine.hero().hand.size(), 1)
	var only: int = engine.hero().hand.object_ids()[0]
	var only_name: String = _name_of(engine, only)

	assert_eq(engine.submit(Choice.YES), "")

	assert_false(engine.pending_decision() is ChooseObjectDecision, "Nothing to choose between.")
	assert_false(engine.hero().hand.object_ids().has(only))
	assert_eq(_name_of(engine, (engine.hero().library.objects().back() as MmGameObject).id), only_name)
	assert_eq(engine.hero().hand.size(), 1, "Then a card is drawn.")


func test_an_illegal_pick_is_refused_and_changes_nothing() -> void:
	var engine: MmEngine = _prophecy_main()
	assert_eq(_cast_prophecy(engine), "")
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")
	assert_eq(engine.submit(Choice.YES), "")
	var asked: ChooseObjectDecision = engine.pending_decision() as ChooseObjectDecision
	var before: String = engine.fingerprint()

	assert_ne(engine.submit(asked.candidates.size()), "", "Not one of the cards.")
	assert_ne(engine.submit(-1), "")
	assert_ne(engine.submit([0]), "", "Not an index.")

	assert_eq(engine.fingerprint(), before)


func test_a_copy_and_a_replay_put_the_same_card_on_the_bottom() -> void:
	var setup: MmEncounterSetup = Scenario.combat_setup(NO_CARDS, _villain_permanents(), _hand())
	var engine: MmEngine = Scenario.permanents_ready_with(setup, NO_CARDS, _villain_permanents(), _hand(), NO_CARDS,
		3, MmTurn.Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	assert_eq(_cast_prophecy(engine), "")
	assert_eq(Scenario.pass_to_yes_or_no(engine), "")
	assert_eq(engine.submit(Choice.YES), "")
	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1))

	assert_eq(engine.submit(1), "")
	assert_eq(copy.submit(1), "")

	var replayed: MmEngine = MmEngine.replay(setup, engine.decision_log())
	assert_eq(replayed.fingerprint(), engine.fingerprint())
	assert_eq(copy.hero().hand.size(), engine.hero().hand.size(), "The copy carries on with the pick.")
	assert_eq(_name_of(copy, (copy.hero().library.objects().back() as MmGameObject).id),
		_name_of(engine, (engine.hero().library.objects().back() as MmGameObject).id))


func test_it_is_saved_with_its_card() -> void:
	var saved: Array[MmCardDefinition] = Scenario.saved_and_loaded(Scenario.free_prophecy(),
		"test_put_from_hand_on_bottom_costs")

	for loaded: MmCardDefinition in saved:
		var paying: MayPayEffect = (loaded.abilities[0] as SpellAbility).effects[1] as MayPayEffect
		assert_true(paying.cost is PutFromHandOnBottomCost)
		assert_true(paying.effect is DrawCardsEffect)


# --- Helpers ---------------------------------------------------------------------------


func _villain_permanents() -> Array[MmCardDefinition]:
	return [Scenario.creature("Wall", 0, 5)]


## A Prophecy, a Bear, a Rock and [param extras].
func _hand(extras: Array[MmCardDefinition] = []) -> Array[MmCardDefinition]:
	var hand: Array[MmCardDefinition] = [Scenario.free_prophecy(), Scenario.creature("Bear", 2, 2),
		Scenario.instant("Rock", Scenario.mana_cost(7), [], [Scenario.gain_life(1, Scenario.you())])]
	hand.append_array(extras)
	return hand


## The Hero's precombat main phase on Game Turn 3, holding the cards of _hand(), the Villain
## having cast a Wall.
func _prophecy_main(extras: Array[MmCardDefinition] = []) -> MmEngine:
	var engine: MmEngine = Scenario.hero_main(NO_CARDS, _hand(extras), _villain_permanents())
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine


## Casts a Prophecy at the Villain's Wall.
func _cast_prophecy(engine: MmEngine) -> String:
	return Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Prophecy"),
		[MmReference.to_object(_wall(engine))])


func _wall(engine: MmEngine) -> int:
	return Scenario.permanent_named(engine, engine.villain().id, "Wall")


func _purge() -> MmCardDefinition:
	return Scenario.instant("Purge", Scenario.mana_cost(0), [], [Scenario.discard(10)])


func _tome() -> MmCardDefinition:
	return Scenario.instant("Tome", Scenario.mana_cost(0), [], [Scenario.draw_cards(1, Scenario.you())])


func _name_of(engine: MmEngine, object_id: int) -> String:
	return engine.game_state().characteristics_of(engine.game_state().object(object_id)).name


func _ids_of(references: Array[MmReference]) -> Array[int]:
	var ids: Array[int] = []
	for reference: MmReference in references:
		ids.append(reference.id)
	return ids


## Why each card moved into a library since the last spell was cast, the Prophecy, in order.
func _reasons_into_library(engine: MmEngine) -> Array[ZoneChangeEvent.Reason]:
	var reasons: Array[ZoneChangeEvent.Reason] = []
	for event: MmEvent in engine.event_log():
		var moved: ZoneChangeEvent = event as ZoneChangeEvent
		if moved == null:
			continue
		if moved.to_zone_kind == MmZone.Kind.STACK:
			reasons.clear()
		elif moved.to_zone_kind == MmZone.Kind.LIBRARY:
			reasons.append(moved.reason)
	return reasons
