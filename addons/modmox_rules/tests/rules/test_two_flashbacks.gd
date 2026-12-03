extends GutTest
## A card with two flashback abilities may be cast from its graveyard with either (CR 118.9,
## 702.34a; engine ADR 0048's addendum): a cast is offered for each that can be paid, the
## first's before the second's, as a card's own flashback and the one the Echoic Mod gives
## it. Twice is a sorcery costing {W}, "You gain 1 life", with "Flashback—Pay 3 life" and
## "Flashback—{1} plus its mana cost"; Elves, "{T}: Add {W}", pay.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step


func test_a_cast_is_offered_for_each_flashback() -> void:
	var engine: MmEngine = _hero_main([Scenario.elf(), Scenario.elf()])
	var twice: int = _twice_in_graveyard(engine)
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision

	var first: int = Scenario.cast_index_with_flashback(decision, twice, 0)
	var second: int = Scenario.cast_index_with_flashback(decision, twice, 1)

	assert_ne(first, -1)
	assert_ne(second, -1)
	assert_lt(first, second, "The first flashback's cast comes first.")


func test_cast_with_its_first_flashback_it_pays_that_cost() -> void:
	var engine: MmEngine = _hero_main([Scenario.elf(), Scenario.elf()])
	var twice: int = _twice_in_graveyard(engine)

	_cast_with_flashback(engine, twice, 0)

	assert_eq(engine.hero().life, 17, "Pay 3 life.")
	assert_eq(_tapped_elves(engine), 0)
	Scenario.resolve_stack(engine)
	assert_eq(engine.hero().life, 18)
	assert_ne(Scenario.card_in_exile(engine, engine.hero(), "Twice"), -1, "CR 702.34a")


func test_cast_with_its_second_flashback_it_pays_that_cost() -> void:
	var engine: MmEngine = _hero_main([Scenario.elf(), Scenario.elf()])
	var twice: int = _twice_in_graveyard(engine)

	_cast_with_flashback(engine, twice, 1)

	assert_eq(engine.hero().life, 20, "No life paid.")
	assert_eq(_tapped_elves(engine), 2, "{1}{W}: its mana cost, {W}, plus {1}.")
	Scenario.resolve_stack(engine)
	assert_eq(engine.hero().life, 21)
	assert_ne(Scenario.card_in_exile(engine, engine.hero(), "Twice"), -1, "CR 702.34a")


func test_only_a_flashback_that_can_be_paid_is_offered() -> void:
	var engine: MmEngine = _hero_main([Scenario.elf()])
	var twice: int = _twice_in_graveyard(engine)
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision

	assert_ne(Scenario.cast_index_with_flashback(decision, twice, 0), -1, "3 life can be paid.")
	assert_eq(Scenario.cast_index_with_flashback(decision, twice, 1), -1, "One Elf cannot pay {1}{W}.")


func test_a_replay_casts_with_the_same_flashback() -> void:
	var engine: MmEngine = _hero_main([Scenario.elf(), Scenario.elf()])
	var twice: int = _twice_in_graveyard(engine)

	_cast_with_flashback(engine, twice, 1)
	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1))

	assert_eq(copy.hero().life, 20)
	assert_true(copy.game_state().object(Scenario.stack_ids(copy)[0]).cast_with_flashback)


## A sorcery costing {W}: "You gain 1 life. Flashback—Pay 3 life. Flashback—{1} plus its
## mana cost".
func _twice() -> MmCardDefinition:
	var twice: MmCardDefinition = Scenario.sorcery("Twice", Scenario.mana_cost(0, [MmMana.Type.WHITE]), [],
		[Scenario.gain_life(1, Scenario.you())])
	twice.abilities.append(Scenario.flashback(null, [Scenario.pay_life(3)]))
	twice.abilities.append(Scenario.flashback_for_mana_cost(Scenario.mana_cost(1)))
	return twice


## Puts Twice from the hand into the graveyard in the upkeep, as a discard would, and passes
## to the precombat main phase; returns it there.
func _twice_in_graveyard(engine: MmEngine) -> int:
	var state: MmGameState = engine.game_state()
	var in_hand: int = Scenario.card_in_hand(engine, engine.hero(), "Twice")
	state.perform(ZoneChangeEvent.new(state.object(in_hand), engine.hero().graveyard, MmZone.BOTTOM, ZoneChangeEvent.Reason.DISCARD))
	assert_eq(Scenario.pass_until_step(engine, Step.PRECOMBAT_MAIN), "")
	return Scenario.card_in_graveyard(engine, engine.hero(), "Twice")


func _cast_with_flashback(engine: MmEngine, object_id: int, flashback_index: int) -> void:
	var decision: PriorityDecision = engine.pending_decision() as PriorityDecision
	assert_eq(engine.submit(Scenario.cast_index_with_flashback(decision, object_id, flashback_index)), "")
	assert_eq(Scenario.auto_pay(engine), "")


func _hero_main(hero_permanents: Array[MmCardDefinition]) -> MmEngine:
	var no_cards: Array[MmCardDefinition] = []
	var extras: Array[MmCardDefinition] = [_twice()]
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_permanents, no_cards, extras)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, hero_permanents, no_cards, extras, no_cards,
		3, Step.UPKEEP)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine


func _tapped_elves(engine: MmEngine) -> int:
	var tapped: int = 0
	for id: int in Scenario.permanents_named(engine, engine.hero().id, "Elf"):
		if engine.game_state().object(id).is_tapped:
			tapped += 1
	return tapped
