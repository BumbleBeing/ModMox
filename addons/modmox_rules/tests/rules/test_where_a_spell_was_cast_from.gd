extends GutTest
## "If this spell was cast from a graveyard" and "If this spell was cast from anywhere other
## than your hand", as Secrets of the Key and Otterball Antics say: where a spell was cast
## from (CR 601.2a), read from the spell on the stack. A copy of a spell was never cast
## (CR 707.10), so it was cast from nowhere. Echo is an instant costing {0}, "You gain 1
## life. If this spell was cast from a graveyard, you gain 10 life instead." with flashback
## {1}{W}, which two Elves pay; Antic is the same with "anywhere other than your hand".
## Twin copies a spell, and Lookout lets the Hero cast any card from the top of their library.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step

## The setup _hero_main() last started from, for a replay.
var _setup: MmEncounterSetup = null


func test_cast_from_the_hand_it_was_not_cast_from_a_graveyard() -> void:
	var engine: MmEngine = _hero_main([_echo()])
	var life: int = engine.hero().life

	assert_eq(Scenario.cast_and_resolve(engine, "Echo"), "")
	Scenario.resolve_stack(engine)

	assert_eq(engine.hero().life, life + 1)


func test_cast_with_flashback_it_was_cast_from_a_graveyard() -> void:
	var engine: MmEngine = _hero_main([_echo()])
	var life: int = _in_graveyard_after_gaining(engine, "Echo")

	assert_eq(Scenario.cast(engine, Scenario.card_in_graveyard(engine, engine.hero(), "Echo")), "")
	Scenario.resolve_stack(engine)

	assert_eq(engine.hero().life, life + 10, "CR 601.2a: it was moved to the stack from a graveyard.")


func test_cast_from_the_hand_it_was_not_cast_from_anywhere_other_than_your_hand() -> void:
	var engine: MmEngine = _hero_main([_antic()])
	var life: int = engine.hero().life

	assert_eq(Scenario.cast_and_resolve(engine, "Antic"), "")
	Scenario.resolve_stack(engine)

	assert_eq(engine.hero().life, life + 1)


func test_cast_with_flashback_it_was_cast_from_anywhere_other_than_your_hand() -> void:
	var engine: MmEngine = _hero_main([_antic()])
	var life: int = _in_graveyard_after_gaining(engine, "Antic")

	assert_eq(Scenario.cast(engine, Scenario.card_in_graveyard(engine, engine.hero(), "Antic")), "")
	Scenario.resolve_stack(engine)

	assert_eq(engine.hero().life, life + 10)


func test_cast_from_the_top_of_a_library_it_was_cast_from_anywhere_other_than_your_hand() -> void:
	var lookout: MmCardDefinition = Scenario.enchantment("Lookout", [LookAtTopOfLibraryAbility.new(), CastFromTopOfLibraryAbility.new()])
	var setup: MmEncounterSetup = Scenario.setup_with(Scenario.cycled([lookout, _antic()]), Scenario.cycled([]))
	var no_cards: Array[MmCardDefinition] = []
	var engine: MmEngine = Scenario.top_ready(setup, [lookout], no_cards, ["Antic"])
	assert_not_null(engine, "No seed gave the needed cards.")
	var life: int = engine.hero().life

	assert_eq(Scenario.cast(engine, engine.hero().library.top().id), "")
	Scenario.resolve_stack(engine)

	assert_eq(engine.hero().life, life + 10)


func test_a_copy_was_never_cast_so_it_was_not_cast_from_a_graveyard() -> void:
	var engine: MmEngine = _hero_main([_echo(), Scenario.free_twin()])
	var life: int = _in_graveyard_after_gaining(engine, "Echo")
	assert_eq(Scenario.cast(engine, Scenario.card_in_graveyard(engine, engine.hero(), "Echo")), "")
	var echo: int = Scenario.stack_ids(engine)[0]

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Twin"), [MmReference.to_object(echo)]), "")
	Scenario.resolve_stack(engine)

	assert_eq(engine.hero().life, life + 10 + 1, "CR 707.10: the card gains 10, its copy was never cast and gains 1.")


func test_a_copy_was_never_cast_so_it_was_not_cast_from_anywhere_other_than_your_hand() -> void:
	var engine: MmEngine = _hero_main([_antic(), Scenario.free_twin()])
	var life: int = engine.hero().life
	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Antic")), "")
	var antic: int = Scenario.stack_ids(engine)[0]

	assert_eq(Scenario.cast(engine, Scenario.card_in_hand(engine, engine.hero(), "Twin"), [MmReference.to_object(antic)]), "")
	Scenario.resolve_stack(engine)

	assert_eq(engine.hero().life, life + 1 + 1, "CR 707.10: neither the card from the hand nor its copy gains 10.")


func test_simulation_copies_and_replays_know_where_it_was_cast_from() -> void:
	var engine: MmEngine = _hero_main([_echo()])
	var life: int = _in_graveyard_after_gaining(engine, "Echo")
	assert_eq(Scenario.cast(engine, Scenario.card_in_graveyard(engine, engine.hero(), "Echo")), "")

	var copy: MmEngine = engine.simulation_copy(engine.hero().id, MmRng.new(1))
	var replayed: MmEngine = MmEngine.replay(_setup, engine.decision_log())

	assert_eq(replayed.fingerprint(), engine.fingerprint())
	Scenario.resolve_stack(copy)
	assert_eq(copy.hero().life, life + 10)


## An instant costing {0}: "You gain 1 life. If this spell was cast from a graveyard, you gain
## 10 life instead." and flashback {1}{W}.
func _echo() -> MmCardDefinition:
	return _bonus_instant("Echo", Scenario.cast_from(MmZone.Kind.GRAVEYARD))


## Echo with "If this spell was cast from anywhere other than your hand".
func _antic() -> MmCardDefinition:
	return _bonus_instant("Antic", Scenario.cast_from(MmZone.Kind.HAND, true))


func _bonus_instant(card_name: String, condition: CastFromZoneCondition) -> MmCardDefinition:
	var definition: MmCardDefinition = Scenario.instant(card_name, Scenario.mana_cost(0), [],
		[Scenario.instead(condition, Scenario.gain_life(1, Scenario.you()), Scenario.gain_life(10, Scenario.you()))])
	definition.abilities.append(Scenario.flashback(Scenario.mana_cost(1, [MmMana.Type.WHITE])))
	return definition


## Casts [param card_name] from the hand and lets it resolve; returns the Hero's life after.
func _in_graveyard_after_gaining(engine: MmEngine, card_name: String) -> int:
	assert_eq(Scenario.cast_and_resolve(engine, card_name), "")
	Scenario.resolve_stack(engine)
	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), card_name), -1)
	return engine.hero().life


func _hero_main(hand: Array[MmCardDefinition]) -> MmEngine:
	var no_cards: Array[MmCardDefinition] = []
	var hero_permanents: Array[MmCardDefinition] = [Scenario.elf(), Scenario.elf()]
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_permanents, no_cards, hand)
	_setup = setup
	var engine: MmEngine = Scenario.permanents_ready_with(setup, hero_permanents, no_cards, hand, no_cards,
		3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
