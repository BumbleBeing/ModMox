extends GutTest
## "Flashback—{1} plus its mana cost" (engine ADR 0048's addendum), as the Echoic Mod gives:
## the flashback cost is the card's mana cost as it reads now with {1} added, as Snapcaster
## Mage's "The flashback cost is equal to its mana cost" is with nothing added. Echo is a
## sorcery costing {W}, "You gain 1 life", with that flashback; Elves, "{T}: Add {W}", pay.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step


func test_it_is_cast_from_the_graveyard_for_its_mana_cost_plus_one() -> void:
	var engine: MmEngine = _hero_main([Scenario.elf(), Scenario.elf()], [_echo(Scenario.mana_cost(0, [MmMana.Type.WHITE]))])
	var echo: int = _echo_in_graveyard(engine)

	assert_true(Scenario.offers_cast(engine, echo))
	assert_eq(Scenario.cast(engine, echo), "")

	assert_eq(_tapped_elves(engine), 2, "{1}{W}: its mana cost, {W}, plus {1}.")
	Scenario.resolve_stack(engine)
	assert_eq(engine.hero().life, 21)
	assert_ne(Scenario.card_in_exile(engine, engine.hero(), "Echo"), -1, "CR 702.34a")


func test_it_is_not_offered_for_its_mana_cost_alone() -> void:
	var engine: MmEngine = _hero_main([Scenario.elf()], [_echo(Scenario.mana_cost(0, [MmMana.Type.WHITE]))])

	var echo: int = _echo_in_graveyard(engine)

	assert_false(Scenario.offers_cast(engine, echo), "One Elf pays {W}, not {1}{W}.")


func test_a_bigger_mana_cost_makes_a_bigger_flashback_cost() -> void:
	var engine: MmEngine = _hero_main([Scenario.elf(), Scenario.elf(), Scenario.elf()],
		[_echo(Scenario.mana_cost(1, [MmMana.Type.WHITE]))])
	var echo: int = _echo_in_graveyard(engine)

	assert_eq(Scenario.cast(engine, echo), "")

	assert_eq(_tapped_elves(engine), 3, "{2}{W}: its mana cost, {1}{W}, plus {1}.")


func test_a_card_with_no_mana_cost_is_never_cast_with_it() -> void:
	var engine: MmEngine = _hero_main([Scenario.elf(), Scenario.elf()], [_echo(null)])

	var echo: int = _echo_in_graveyard(engine)

	assert_false(Scenario.offers_cast(engine, echo), "CR 118.6: a cost made from no mana cost can't be paid.")


## A sorcery costing [param cost]: "You gain 1 life. Flashback—{1} plus its mana cost".
func _echo(cost: MmManaCost) -> MmCardDefinition:
	var echo: MmCardDefinition = Scenario.sorcery("Echo", cost, [], [Scenario.gain_life(1, Scenario.you())])
	echo.abilities.append(Scenario.flashback_for_mana_cost(Scenario.mana_cost(1)))
	return echo


## Puts Echo from the hand into the graveyard in the upkeep, as a discard would, and passes to
## the precombat main phase; returns it there.
func _echo_in_graveyard(engine: MmEngine) -> int:
	var state: MmGameState = engine.game_state()
	var in_hand: int = Scenario.card_in_hand(engine, engine.hero(), "Echo")
	state.perform(ZoneChangeEvent.new(state.object(in_hand), engine.hero().graveyard, MmZone.BOTTOM, ZoneChangeEvent.Reason.DISCARD))
	assert_eq(Scenario.pass_until_step(engine, Step.PRECOMBAT_MAIN), "")
	return Scenario.card_in_graveyard(engine, engine.hero(), "Echo")


func _hero_main(hero_permanents: Array[MmCardDefinition], hero_extras: Array[MmCardDefinition]) -> MmEngine:
	var no_cards: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_permanents, no_cards, hero_extras)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, hero_permanents, no_cards, hero_extras, no_cards,
		3, Step.UPKEEP)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine


func _tapped_elves(engine: MmEngine) -> int:
	var tapped: int = 0
	for id: int in Scenario.permanents_named(engine, engine.hero().id, "Elf"):
		if engine.game_state().object(id).is_tapped:
			tapped += 1
	return tapped
