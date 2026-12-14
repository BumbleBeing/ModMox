extends GutTest
## Escape (CR 702.138a, engine ADR 0131): a card with escape may be cast from its owner's
## graveyard by paying its escape cost instead of its mana cost (an alternative cost,
## CR 118.9), with its card type's usual timing. Unlike flashback, nothing changes where it
## goes: an escaped sorcery leaves the stack for its owner's graveyard, and may escape again.
## Flee is a sorcery costing {0}, "You gain 1 life. Escape—{1}{W}, Exile two other cards from
## your graveyard", after Satyr's Cunning; two Elves, "{T}: Add {W}", pay, and Husks, 0/0
## creatures costing {0} that die as they enter, fill the graveyard.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const Reason := ZoneChangeEvent.Reason

## The setup _hero_main() last started from, for a replay.
var _setup: MmEncounterSetup = null


func test_a_card_with_escape_in_your_graveyard_is_cast_for_its_escape_cost() -> void:
	var engine: MmEngine = _hero_main([Scenario.elf(), Scenario.elf()], [_flee(), _husk("Husk A"), _husk("Husk B")])
	var flee: int = _flee_with_two_husks(engine)
	assert_eq(engine.hero().life, 21, "Cast from the hand for {0}, it gained 1 life.")
	assert_eq(_tapped_elves(engine), 0, "From the hand it cost its mana cost, {0}.")

	assert_ne(Scenario.cast_index_escaped(engine.pending_decision() as PriorityDecision, flee), -1)
	_escape(engine, flee)

	assert_eq(_tapped_elves(engine), 2, "CR 118.9: it cost its escape cost, {1}{W}.")
	for husk: String in ["Husk A", "Husk B"]:
		assert_ne(Scenario.card_in_exile(engine, engine.hero(), husk), -1, husk + " was exiled to pay for it.")
	assert_eq(Scenario.names(engine, engine.game_state().stack), ["Flee"])
	Scenario.resolve_stack(engine)
	assert_eq(engine.hero().life, 22)


func test_the_card_itself_is_never_one_of_the_other_cards() -> void:
	var engine: MmEngine = _hero_main([Scenario.elf(), Scenario.elf()], [_flee(), _husk("Husk A"), _husk("Husk B")])
	var flee: int = _flee_with_two_husks(engine)

	assert_eq(engine.submit(Scenario.cast_index_escaped(engine.pending_decision() as PriorityDecision, flee)), "")

	var asked: ChooseObjectDecision = engine.pending_decision() as ChooseObjectDecision
	assert_not_null(asked, "Its cost asks which cards to exile.")
	if asked == null:
		return
	assert_eq(asked.purpose, ChooseObjectDecision.Purpose.EXILE_FROM_GRAVEYARD)
	assert_eq(asked.exile_count, 2)
	var names: Array[String] = []
	for candidate: MmReference in asked.candidates:
		names.append(engine.game_state().characteristics_of(engine.game_state().object(candidate.id)).name)
	assert_eq(names, ["Husk A", "Husk B"] as Array[String], "Flee is on the stack, and not among them.")


func test_it_is_not_offered_with_only_one_other_card_in_the_graveyard() -> void:
	var engine: MmEngine = _hero_main([Scenario.elf(), Scenario.elf()], [_flee(), _husk("Husk A")])
	assert_eq(Scenario.cast_and_resolve(engine, "Flee"), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Husk A"), "")

	var flee: int = Scenario.card_in_graveyard(engine, engine.hero(), "Flee")

	assert_eq(engine.hero().graveyard.size(), 2, "Flee and one Husk.")
	assert_eq(Scenario.cast_index_escaped(engine.pending_decision() as PriorityDecision, flee), -1,
		"Two other cards: Flee itself never counts.")


func test_it_is_not_offered_without_the_mana_for_its_escape_cost() -> void:
	var engine: MmEngine = _hero_main([Scenario.elf()], [_flee(), _husk("Husk A"), _husk("Husk B")])

	var flee: int = _flee_with_two_husks(engine)

	assert_false(Scenario.offers_cast(engine, flee), "One Elf cannot pay {1}{W}.")


func test_escaped_it_goes_back_to_its_owners_graveyard_as_it_resolves() -> void:
	var engine: MmEngine = _hero_main([Scenario.elf(), Scenario.elf()], [_flee(), _husk("Husk A"), _husk("Husk B")])
	_escape(engine, _flee_with_two_husks(engine))
	assert_false(engine.game_state().object(Scenario.stack_ids(engine)[0]).cast_with_flashback)

	Scenario.resolve_stack(engine)

	var flee: int = Scenario.card_in_graveyard(engine, engine.hero(), "Flee")
	assert_ne(flee, -1, "CR 702.138a: no exile, as flashback's.")
	assert_eq(Scenario.card_in_exile(engine, engine.hero(), "Flee"), -1)
	var last: ZoneChangeEvent = _last_move_of(engine, flee)
	assert_eq([last.from_zone_kind, last.to_zone_kind, last.reason], [MmZone.Kind.STACK, MmZone.Kind.GRAVEYARD, Reason.RESOLVED])


func test_it_may_escape_again_with_two_more_cards() -> void:
	var costs: Array[MmCost] = [Scenario.exile_other_cards(2)]
	var free_flee: MmCardDefinition = _flee(Scenario.escape(null, costs))
	var engine: MmEngine = _hero_main([], [free_flee, _husk("Husk A"), _husk("Husk B"), _husk("Husk C"), _husk("Husk D")])
	var flee: int = _flee_with_two_husks(engine)
	_escape(engine, flee)
	Scenario.resolve_stack(engine)
	flee = Scenario.card_in_graveyard(engine, engine.hero(), "Flee")
	assert_eq(Scenario.cast_index_escaped(engine.pending_decision() as PriorityDecision, flee), -1, "No other cards left.")

	for husk: String in ["Husk C", "Husk D"]:
		assert_eq(Scenario.cast_and_resolve(engine, husk), "")

	assert_ne(Scenario.cast_index_escaped(engine.pending_decision() as PriorityDecision, flee), -1)
	_escape(engine, flee)
	Scenario.resolve_stack(engine)
	assert_eq(engine.hero().life, 23, "Once from the hand and twice from the graveyard.")
	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Flee"), -1)


func test_countered_it_goes_to_its_owners_graveyard() -> void:
	var engine: MmEngine = _hero_main([Scenario.elf(), Scenario.elf()],
		[_flee(), _husk("Husk A"), _husk("Husk B"), Scenario.free_counter("Negate")])
	_escape(engine, _flee_with_two_husks(engine))
	var spell: int = Scenario.stack_ids(engine)[0]

	Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Negate"), [MmReference.to_object(spell)])
	Scenario.resolve_stack(engine)

	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Flee"), -1)
	assert_eq(Scenario.card_in_exile(engine, engine.hero(), "Flee"), -1)
	assert_eq(engine.hero().life, 21, "It did not resolve.")


func test_it_keeps_its_card_types_timing() -> void:
	var engine: MmEngine = _hero_main([Scenario.elf(), Scenario.elf()], [_flee(), _husk("Husk A"), _husk("Husk B")])
	var flee: int = _flee_with_two_husks(engine)

	Scenario.pass_until_step(engine, Step.END)

	assert_false(Scenario.offers_cast(engine, flee), "CR 702.138a, 307.1: a sorcery only in a main phase with an empty stack.")


func test_from_the_hand_it_is_cast_for_its_mana_cost_alone() -> void:
	var engine: MmEngine = _hero_main([Scenario.elf(), Scenario.elf()], [_flee()])
	var flee: int = Scenario.card_in_hand(engine, engine.hero(), "Flee")
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision

	assert_ne(Scenario.cast_index_escaped(decision, flee, false), -1)
	assert_eq(Scenario.cast_index_escaped(decision, flee), -1, "Escape works only from its owner's graveyard.")


func test_a_card_in_an_opponents_graveyard_is_not_offered() -> void:
	var hero_permanents: Array[MmCardDefinition] = [Scenario.elf(), Scenario.elf()]
	var no_costs: Array[MmCost] = []
	var villain_flee: MmCardDefinition = _flee(Scenario.escape(null, no_costs))
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_permanents, [], [], [villain_flee])
	var engine: MmEngine = Scenario.find_engine(setup, func(running: MmEngine) -> bool:
		if Scenario.play_until_step(running, 1, Step.PRECOMBAT_MAIN) != "":
			return false
		for definition: MmCardDefinition in hero_permanents:
			if Scenario.cast_and_resolve(running, definition.name) != "":
				return false
		if Scenario.play_until_step(running, 2, Step.PRECOMBAT_MAIN) != "":
			return false
		if Scenario.cast_and_resolve(running, "Flee") != "":
			return false
		return Scenario.play_until_step(running, 3, Step.PRECOMBAT_MAIN) == "")
	assert_not_null(engine, "No seed gave the needed hands.")
	var theirs: int = Scenario.card_in_graveyard(engine, engine.villain(), "Flee")
	assert_ne(theirs, -1)

	assert_false(Scenario.offers_cast(engine, theirs), "CR 702.138a: its owner's graveyard only.")


func test_with_flashback_too_each_is_a_cast_of_its_own() -> void:
	var both: MmCardDefinition = _flee()
	both.abilities.append(Scenario.flashback(Scenario.mana_cost(0, [MmMana.Type.WHITE])))
	var engine: MmEngine = _hero_main([Scenario.elf(), Scenario.elf()], [both, _husk("Husk A"), _husk("Husk B")])
	var flee: int = _flee_with_two_husks(engine)
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision

	var with_flashback: int = Scenario.cast_index_with_flashback(decision, flee, 0)
	var escaped: int = Scenario.cast_index_escaped(decision, flee)

	assert_ne(with_flashback, -1)
	assert_ne(escaped, -1)
	assert_lt(with_flashback, escaped, "The escape cast comes after the flashback casts.")
	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1))
	assert_eq(copy.submit(with_flashback), "")
	assert_eq(Scenario.auto_pay(copy), "")
	Scenario.resolve_stack(copy)
	assert_ne(Scenario.card_in_exile(copy, copy.hero(), "Flee"), -1, "CR 702.34a: with flashback it is exiled.")
	_escape(engine, flee)
	Scenario.resolve_stack(engine)
	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Flee"), -1, "CR 118.9a: escaped, it is not.")


func test_a_cost_reduction_takes_mana_off_its_escape_cost() -> void:
	var cheaper: MmCardDefinition = _flee()
	cheaper.abilities.append(Scenario.cost_reduction(Scenario.constant(1)))
	var engine: MmEngine = _hero_main([Scenario.elf()], [cheaper, _husk("Husk A"), _husk("Husk B")])
	var flee: int = _flee_with_two_husks(engine)

	assert_ne(Scenario.cast_index_escaped(engine.pending_decision() as PriorityDecision, flee), -1,
		"CR 118.7: {1}{W} less {1} is {W}, which one Elf pays.")
	_escape(engine, flee)

	assert_eq(_tapped_elves(engine), 1)
	assert_eq(Scenario.names(engine, engine.game_state().stack), ["Flee"])


func test_canceling_the_cast_puts_everything_back() -> void:
	var engine: MmEngine = _hero_main([Scenario.elf(), Scenario.elf()], [_flee(), _husk("Husk A"), _husk("Husk B")])
	var flee: int = _flee_with_two_husks(engine)
	assert_eq(engine.submit(Scenario.cast_index_escaped(engine.pending_decision() as PriorityDecision, flee)), "")
	assert_eq(engine.submit(0), "", "One Husk exiled.")

	assert_eq(engine.cancel_cast(), "")

	assert_eq(Scenario.card_in_graveyard(engine, engine.hero(), "Flee"), flee, "CR 728: as it was.")
	for husk: String in ["Husk A", "Husk B"]:
		assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), husk), -1, husk + " is back in the graveyard.")
	assert_true(engine.game_state().stack.is_empty())


func test_copies_and_replays_cast_it_the_same_way() -> void:
	var engine: MmEngine = _hero_main([Scenario.elf(), Scenario.elf()], [_flee(), _husk("Husk A"), _husk("Husk B")])
	_escape(engine, _flee_with_two_husks(engine))

	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1))
	var replayed: MmEngine = MmEngine.replay(_setup, engine.decision_log())

	assert_eq(replayed.fingerprint(), engine.fingerprint())
	Scenario.resolve_stack(copy)
	assert_ne(Scenario.card_in_graveyard(copy, copy.hero(), "Flee"), -1)


func test_it_is_saved_with_its_card() -> void:
	var saved: Array[MmCardDefinition] = Scenario.saved_and_loaded(_flee(), "test_escape")

	for loaded: MmCardDefinition in saved:
		var escape: EscapeAbility = loaded.abilities[1] as EscapeAbility
		assert_not_null(escape)
		if escape == null:
			continue
		assert_eq([escape.mana_cost.generic, escape.mana_cost.symbols], [1, [MmMana.Type.WHITE]])
		var exiling: ExileFromGraveyardCost = escape.costs[0] as ExileFromGraveyardCost
		assert_eq([exiling.count, exiling.is_other, exiling.filter], [2, true, null])


# --- Helpers ---------------------------------------------------------------------------


## A sorcery costing {0}: "You gain 1 life." with [param keyword], "Escape—{1}{W}, Exile two
## other cards from your graveyard" unless another is given.
func _flee(keyword: EscapeAbility = null) -> MmCardDefinition:
	var costs: Array[MmCost] = [Scenario.exile_other_cards(2)]
	var flee: MmCardDefinition = Scenario.sorcery("Flee", Scenario.mana_cost(0), [], [Scenario.gain_life(1, Scenario.you())])
	flee.abilities.append(Scenario.escape(Scenario.mana_cost(1, [MmMana.Type.WHITE]), costs) if keyword == null else keyword)
	return flee


## A 0/0 creature costing {0}, which dies as it enters and so puts a card into its owner's
## graveyard.
func _husk(card_name: String) -> MmCardDefinition:
	return Scenario.creature(card_name, 0, 0)


## Casts Flee, Husk A and Husk B from the hand and lets each resolve; returns Flee in the
## graveyard.
func _flee_with_two_husks(engine: MmEngine) -> int:
	for card_name: String in ["Flee", "Husk A", "Husk B"]:
		assert_eq(Scenario.cast_and_resolve(engine, card_name), "")
	Scenario.resolve_stack(engine)
	return Scenario.card_in_graveyard(engine, engine.hero(), "Flee")


## Casts [param flee] from the graveyard for its escape cost, exiling the first two cards
## offered, and pays its mana.
func _escape(engine: MmEngine, flee: int) -> void:
	assert_eq(engine.submit(Scenario.cast_index_escaped(engine.pending_decision() as PriorityDecision, flee)), "")
	for pick: int in 2:
		assert_true(engine.pending_decision() is ChooseObjectDecision, "Pick %d is asked." % pick)
		assert_eq(engine.submit(0), "")
	assert_eq(Scenario.auto_pay(engine), "")


func _hero_main(hero_permanents: Array[MmCardDefinition], hero_extras: Array[MmCardDefinition]) -> MmEngine:
	var no_cards: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_permanents, no_cards, hero_extras)
	_setup = setup
	var engine: MmEngine = Scenario.permanents_ready_with(setup, hero_permanents, no_cards, hero_extras, no_cards,
		3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine


func _tapped_elves(engine: MmEngine) -> int:
	var tapped: int = 0
	for id: int in Scenario.permanents_named(engine, engine.hero().id, "Elf"):
		if engine.game_state().object(id).is_tapped:
			tapped += 1
	return tapped


## The last zone change of the card that is now [param object_id].
func _last_move_of(engine: MmEngine, object_id: int) -> ZoneChangeEvent:
	var card_id: int = engine.game_state().object(object_id).card_id
	var moves: Array[MmEvent] = Scenario.events_of(engine, ZoneChangeEvent)
	for index: int in range(moves.size() - 1, -1, -1):
		var move: ZoneChangeEvent = moves[index] as ZoneChangeEvent
		if move.card_id == card_id:
			return move
	return null
