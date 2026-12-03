extends GutTest
## Storm (CR 702.40a): "When you cast this spell, copy it for each other spell cast before it
## this turn. You may choose new targets for the copies." It triggers on the stack, as its
## spell becomes cast (engine ADR 0083), and counts every spell cast before it this turn, by
## either player, a countered one too, and never a copy, which is not cast (CR 707.10). Its
## copies are made even if the spell has been countered by then, from the spell as it last
## existed (engine ADR 0083's addendum). Each copy's controller may keep each of its targets,
## even one no longer legal, or choose a new legal one (CR 707.10c). Storm Shock is an
## instant costing {0}, "Storm Shock deals 1 damage to any target", with storm; Gift an
## instant costing {0}, "You gain 1 life".

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step


func test_a_first_spell_is_not_copied() -> void:
	var engine: MmEngine = _hero_main([Scenario.storm_shock("Storm Shock", 1)])
	var life: int = engine.villain().life

	assert_eq(_cast_at_villain(engine, "Storm Shock"), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.events_of(engine, SpellCopiedEvent).size(), 0)
	assert_eq(engine.villain().life, life - 1)


func test_the_third_spell_this_turn_is_copied_twice() -> void:
	var engine: MmEngine = _hero_main([_gift("Gift"), _gift("Gift Again"), Scenario.storm_shock("Storm Shock", 1)])
	var life: int = engine.villain().life
	assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Gift Again"), "")

	assert_eq(_cast_at_villain(engine, "Storm Shock"), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.events_of(engine, SpellCopiedEvent).size(), 2)
	assert_eq(engine.villain().life, life - 3, "The spell and its two copies, each at the Villain.")


func test_the_copies_go_on_the_stack_above_the_spell() -> void:
	var engine: MmEngine = _hero_main([_gift("Gift"), _gift("Gift Again"), Scenario.storm_shock("Storm Shock", 1)])
	assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Gift Again"), "")
	assert_eq(_cast_at_villain(engine, "Storm Shock"), "")
	var spell: int = engine.game_state().stack.objects()[0].id

	assert_eq(_resolve_top(engine), "")
	_keep_targets(engine)

	var stack: Array[MmGameObject] = engine.game_state().stack.objects()
	assert_eq(stack.size(), 3)
	assert_eq(stack[0].id, spell)
	assert_true(stack[1].is_copy and stack[2].is_copy, "CR 707.10: copies, not cast.")


func test_a_copy_is_never_counted() -> void:
	var engine: MmEngine = _hero_main([_gift("Gift"), Scenario.storm_shock("Storm Shock", 1),
		Scenario.storm_shock("Second Storm", 1)])
	var life: int = engine.villain().life
	assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")
	assert_eq(_cast_at_villain(engine, "Storm Shock"), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(engine.villain().life, life - 2, "Storm Shock and one copy.")

	assert_eq(_cast_at_villain(engine, "Second Storm"), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.villain().life, life - 2 - 3, "Gift and Storm Shock were cast before it; the copy was not.")


func test_a_spell_the_other_player_cast_counts() -> void:
	var engine: MmEngine = _hero_main([_gift("Gift"), Scenario.storm_shock("Storm Shock", 1)], [_gift("Their Gift")])
	var life: int = engine.villain().life
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Gift")), "")
	assert_eq(Scenario.pass_priority(engine), "")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.villain(), "Their Gift")), "", "In response.")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(_cast_at_villain(engine, "Storm Shock"), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.villain().life, life + 1 - 3, "Two copies: Gift and Their Gift.")


func test_countered_in_response_its_copies_are_still_made() -> void:
	var engine: MmEngine = _hero_main([_gift("Gift"), Scenario.storm_shock("Storm Shock", 1), Scenario.free_counter("Negate")])
	var life: int = engine.villain().life
	assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")
	assert_eq(_cast_at_villain(engine, "Storm Shock"), "")
	var spell: int = engine.game_state().stack.objects()[0].id

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Negate"), [MmReference.to_object(spell)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Storm Shock"), -1, "Countered.")
	assert_eq(Scenario.events_of(engine, SpellCopiedEvent).size(), 1, "Gift came before it; Negate after.")
	assert_eq(engine.villain().life, life - 1, "The copy, as the spell last was, at the Villain.")


func test_a_copy_may_be_aimed_at_a_new_target() -> void:
	var engine: MmEngine = _hero_main([_gift("Gift"), _gift("Gift Again"), Scenario.storm_shock("Storm Shock", 1)],
		[], [Scenario.creature("Wolf", 1, 1)])
	var life: int = engine.villain().life
	var wolf: int = Scenario.permanent_named(engine, engine.villain().id, "Wolf")
	assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Gift Again"), "")
	assert_eq(_cast_at_villain(engine, "Storm Shock"), "")
	assert_eq(_resolve_top(engine), "")

	var first: ChooseNewTargetDecision = engine.pending_decision() as ChooseNewTargetDecision
	assert_not_null(first, "CR 707.10c: asked for the first copy.")
	assert_eq(first.player_id, engine.hero().id)
	assert_true(first.candidates[first.kept].equals(MmReference.to_player(engine.villain().id)), "Its target now.")
	assert_eq(engine.submit(_index_of(first, MmReference.to_object(wolf))), "")
	var second: ChooseNewTargetDecision = engine.pending_decision() as ChooseNewTargetDecision
	assert_not_null(second, "Then the second copy.")
	assert_eq(engine.submit(second.kept), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.permanent_named(engine, engine.villain().id, "Wolf"), -1, "The first copy killed it.")
	assert_eq(engine.villain().life, life - 2, "The spell and the second copy.")


func test_a_new_target_is_a_target_the_copy_becomes_aimed_at() -> void:
	var engine: MmEngine = _hero_main([_gift("Gift"), Scenario.storm_shock("Storm Shock", 1)], [], [Scenario.creature("Wolf", 1, 1)])
	var wolf: int = Scenario.permanent_named(engine, engine.villain().id, "Wolf")
	assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")
	assert_eq(_cast_at_villain(engine, "Storm Shock"), "")
	assert_eq(_resolve_top(engine), "")
	var chosen: int = Scenario.events_of(engine, TargetChosenEvent).size()

	var decision: ChooseNewTargetDecision = engine.pending_decision() as ChooseNewTargetDecision
	assert_eq(engine.submit(_index_of(decision, MmReference.to_object(wolf))), "")

	var events: Array[MmEvent] = Scenario.events_of(engine, TargetChosenEvent)
	assert_eq(events.size(), chosen + 1, "Ward and the like see it (CR 115.1).")
	assert_true((events.back() as TargetChosenEvent).target.equals(MmReference.to_object(wolf)))


func test_a_copy_of_a_spell_with_no_targets_asks_nothing() -> void:
	var storm_gift: MmCardDefinition = _gift("Storm Gift")
	storm_gift.abilities.append(StormAbility.new())
	var engine: MmEngine = _hero_main([_gift("Gift"), storm_gift])
	var life: int = engine.hero().life
	assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Storm Gift")), "")

	assert_eq(_resolve_top(engine), "")

	assert_true(engine.pending_decision() is PriorityDecision)
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(engine.hero().life, life + 3)


func test_copies_and_replays_carry_on_from_a_new_target_choice() -> void:
	var hand: Array[MmCardDefinition] = [_gift("Gift"), _gift("Gift Again"), Scenario.storm_shock("Storm Shock", 1)]
	var no_cards: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(no_cards, no_cards, hand)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, no_cards, no_cards, hand, no_cards, 3, Step.PRECOMBAT_MAIN)
	assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Gift Again"), "")
	assert_eq(_cast_at_villain(engine, "Storm Shock"), "")
	assert_eq(_resolve_top(engine), "")
	assert_true(engine.pending_decision() is ChooseNewTargetDecision)

	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1))

	assert_true(copy.pending_decision() is ChooseNewTargetDecision, "The copy asks the same.")
	assert_eq(Scenario.resolve_stack(copy), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(copy.villain().life, engine.villain().life)
	var replayed: MmEngine = MmEngine.replay(setup, engine.decision_log())
	assert_eq(replayed.fingerprint(), engine.fingerprint())


# --- Helpers ---------------------------------------------------------------------------


func _gift(card_name: String) -> MmCardDefinition:
	return Scenario.instant(card_name, Scenario.mana_cost(0), [], [Scenario.gain_life(1, Scenario.you())])


func _cast_at_villain(engine: MmEngine, card_name: String) -> String:
	return Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), card_name),
		[MmReference.to_player(engine.villain().id)])


## Both players pass, so the top of the stack resolves.
func _resolve_top(engine: MmEngine) -> String:
	var error: String = Scenario.pass_priority(engine)
	return error if error != "" else Scenario.pass_priority(engine)


## Keeps every target of every copy asked about now.
func _keep_targets(engine: MmEngine) -> void:
	while engine.pending_decision() is ChooseNewTargetDecision:
		assert_eq(engine.submit((engine.pending_decision() as ChooseNewTargetDecision).kept), "")


func _index_of(decision: ChooseNewTargetDecision, wanted: MmReference) -> int:
	for index: int in decision.candidates.size():
		if decision.candidates[index].equals(wanted):
			return index
	return -1


func _hero_main(hand: Array[MmCardDefinition], villain_hand: Array[MmCardDefinition] = [],
		villain_permanents: Array[MmCardDefinition] = []) -> MmEngine:
	var no_cards: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(no_cards, villain_permanents, hand, villain_hand)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, no_cards, villain_permanents, hand, villain_hand,
		3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
