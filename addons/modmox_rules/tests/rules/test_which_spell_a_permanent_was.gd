extends GutTest
## "When this creature enters, if it was the second spell you cast this turn, ..." (CR 603.4,
## 601.2i), as Codespell Cleric says: a permanent that a cast spell became (CR 608.3) keeps
## which spell it was (MmGameObject.cast_spell_object_id), and its place among its
## controller's spells is the one fixed as it became cast, so spells cast in response never
## change it. A permanent that was never cast, as one put onto the battlefield or the token a
## copy of a spell becomes (CR 707.10), was no spell you cast (engine ADR 0083's fifth
## addendum).

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const PLUS := MmCounter.Kind.PLUS_ONE_PLUS_ONE

## The setup _hero_main() last started from, for a replay.
var _setup: MmEncounterSetup = null


func test_cast_as_your_second_spell_it_puts_a_counter_on_its_target() -> void:
	var engine: MmEngine = _hero_main([_pup()], [_gift(), Scenario.cleric()])
	var pup: int = Scenario.permanent_named(engine, engine.hero().id, "Pup")
	assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Cleric"), "")
	assert_true(engine.pending_decision() is ChooseTargetDecision, "Its trigger's target.")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(pup)), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.triggers_of(engine, "Cleric"), 1)
	assert_eq(Scenario.counters_on(engine, pup, PLUS), 1)


func test_cast_as_your_first_spell_it_does_not_trigger() -> void:
	var engine: MmEngine = _hero_main([_pup()], [Scenario.cleric()])

	assert_eq(Scenario.cast_and_resolve(engine, "Cleric"), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.triggers_of(engine, "Cleric"), 0, "CR 603.4: the \"if\" is false, so it never triggers.")
	assert_eq(_counters_put(engine), 0)


func test_cast_as_your_third_spell_it_does_not_trigger() -> void:
	var engine: MmEngine = _hero_main([_pup()], [_gift(), _gift("Second Gift"), Scenario.cleric()])
	assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Second Gift"), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Cleric"), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.triggers_of(engine, "Cleric"), 0, "The second only.")
	assert_eq(_counters_put(engine), 0)


func test_a_spell_cast_in_response_does_not_make_the_first_your_second() -> void:
	var engine: MmEngine = _hero_main([_pup()], [Scenario.cleric(), _gift()])
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Cleric")), "")

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Gift")), "",
		"Cast while the Cleric is on the stack.")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.permanent_named(engine, engine.hero().id, "Cleric"), -1)
	assert_eq(engine.hero().spells_cast_this_turn, 2, "Two spells cast as it entered.")
	assert_eq(Scenario.triggers_of(engine, "Cleric"), 0, "It was the first, fixed as it became cast (CR 601.2i).")
	assert_eq(_counters_put(engine), 0)


func test_a_spell_cast_in_response_does_not_take_its_place_as_your_second() -> void:
	var engine: MmEngine = _hero_main([_pup()], [_gift(), Scenario.cleric(), _gift("Second Gift")])
	assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Cleric")), "")

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Second Gift")), "",
		"Cast while the Cleric is on the stack.")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(engine.hero().spells_cast_this_turn, 3, "Three spells cast as it entered.")
	assert_eq(Scenario.triggers_of(engine, "Cleric"), 1, "It was the second.")
	assert_eq(_counters_put(engine), 1)


func test_the_other_players_spells_do_not_count() -> void:
	var engine: MmEngine = _hero_main([], [Scenario.cleric()], [_gift("Their Gift")])
	assert_eq(Scenario.pass_priority(engine), "", "The Villain may cast in the Hero's main phase.")
	assert_eq(Scenario.cast_and_resolve(engine, "Their Gift"), "")
	assert_eq(engine.villain().spells_cast_this_turn, 1)
	assert_eq((engine.pending_decision() as PriorityDecision).player_id, engine.hero().id)

	assert_eq(Scenario.cast_and_resolve(engine, "Cleric"), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.triggers_of(engine, "Cleric"), 0, "The second spell this turn, but the first the Hero cast.")


func test_a_permanent_put_onto_the_battlefield_was_never_cast() -> void:
	var engine: MmEngine = _hero_main([Scenario.cleric()], [Scenario.free_shock("Shock", 1), Scenario.free_reanimate("Reanimate")])
	var before: int = Scenario.triggers_of(engine, "Cleric")
	var cleric: int = Scenario.permanent_named(engine, engine.hero().id, "Cleric")
	assert_eq(Scenario.cast_and_resolve(engine, "Shock", [MmReference.to_object(cleric)]), "")
	var dead: int = Scenario.card_in_graveyard(engine, engine.hero(), "Cleric")
	assert_ne(dead, -1, "Shock killed it.")

	assert_eq(Scenario.cast_and_resolve(engine, "Reanimate", [MmReference.to_object(dead)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_ne(Scenario.permanent_named(engine, engine.hero().id, "Cleric"), -1, "It is back.")
	assert_eq(engine.hero().spells_cast_this_turn, 2, "Reanimate was the second spell.")
	assert_eq(Scenario.triggers_of(engine, "Cleric"), before, "It entered without being cast.")


func test_a_copy_of_it_was_never_cast() -> void:
	var engine: MmEngine = _hero_main([], [_gift(), Scenario.cleric(), Scenario.free_twin()])
	assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Cleric")), "")
	var spell: int = Scenario.stack_ids(engine)[0]

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Twin"), [MmReference.to_object(spell)]), "")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.permanents_named(engine, engine.hero().id, "Cleric").size(), 2, "The card and the token its copy became.")
	assert_eq(Scenario.triggers_of(engine, "Cleric"), 1, "CR 707.10: only the card was cast, as the second spell.")
	assert_eq(_counters_put(engine), 1)


func test_it_still_holds_as_its_trigger_resolves_once_the_cleric_has_left() -> void:
	var engine: MmEngine = _hero_main([_pup()], [_gift(), Scenario.cleric(), Scenario.free_bounce("Bounce")])
	var pup: int = Scenario.permanent_named(engine, engine.hero().id, "Pup")
	assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Cleric"), "")
	assert_eq(Scenario.choose_target(engine, MmReference.to_object(pup)), "")
	var cleric: int = Scenario.permanent_named(engine, engine.hero().id, "Cleric")

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Bounce"), [MmReference.to_object(cleric)]), "",
		"Cast in response to its trigger.")
	assert_eq(Scenario.resolve_stack(engine), "")

	assert_eq(Scenario.permanent_named(engine, engine.hero().id, "Cleric"), -1, "Bounce returned it to its owner's hand.")
	assert_eq(Scenario.counters_on(engine, pup, PLUS), 1, "CR 603.4: asked again as it resolves, of the Cleric as it last existed.")
	assert_eq(Scenario.cast_and_resolve(engine, "Cleric"), "")
	assert_eq(Scenario.resolve_stack(engine), "")
	assert_eq(Scenario.triggers_of(engine, "Cleric"), 1, "Cast again, it is a new object, and the fourth spell.")


func test_simulation_copies_and_replays_know_which_spell_it_was() -> void:
	var engine: MmEngine = _hero_main([_pup()], [_gift(), Scenario.cleric()])
	var pup: int = Scenario.permanent_named(engine, engine.hero().id, "Pup")
	assert_eq(Scenario.cast_and_resolve(engine, "Gift"), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Cleric"), "")
	assert_true(engine.pending_decision() is ChooseTargetDecision, "Its trigger's target.")

	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1))
	var replayed: MmEngine = MmEngine.replay(_setup, engine.decision_log())

	assert_eq(replayed.fingerprint(), engine.fingerprint())
	assert_eq(Scenario.choose_target(copy, MmReference.to_object(pup)), "")
	assert_eq(Scenario.resolve_stack(copy), "")
	assert_eq(Scenario.counters_on(copy, pup, PLUS), 1, "The copy's Cleric still knows it was the second spell.")


func test_it_is_saved_with_its_card() -> void:
	var saved: Array[MmCardDefinition] = Scenario.saved_and_loaded(Scenario.cleric(), "test_which_spell_a_permanent_was")

	for loaded: MmCardDefinition in saved:
		var condition: NthSpellCastThisTurnCondition = (loaded.abilities[0] as TriggeredAbility).condition \
			as NthSpellCastThisTurnCondition
		assert_not_null(condition)
		assert_eq(condition.nth, 2)


# --- Helpers ---------------------------------------------------------------------------


## An instant costing {0}: "You gain 1 life."
func _gift(card_name: String = "Gift") -> MmCardDefinition:
	return Scenario.instant(card_name, Scenario.mana_cost(0), [], [Scenario.gain_life(1, Scenario.you())])


## A 1/1 creature costing {0}, a target for the Cleric's counter.
func _pup() -> MmCardDefinition:
	return Scenario.creature("Pup", 1, 1)


## The +1/+1 counters on every permanent on the battlefield.
func _counters_put(engine: MmEngine) -> int:
	var total: int = 0
	for permanent: MmGameObject in engine.game_state().battlefield.objects():
		total += permanent.counters_of(PLUS)
	return total


## The Hero in their first main phase of Game Turn 3 with [param hero_permanents] cast on
## Game Turn 1, holding [param hand]; the Villain holds [param villain_hand].
func _hero_main(hero_permanents: Array[MmCardDefinition], hand: Array[MmCardDefinition],
		villain_hand: Array[MmCardDefinition] = []) -> MmEngine:
	var no_cards: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_permanents, no_cards, hand, villain_hand)
	_setup = setup
	var engine: MmEngine = Scenario.permanents_ready_with(setup, hero_permanents, no_cards, hand, villain_hand, 3,
		Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
