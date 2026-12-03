extends GutTest
## "If this creature would die, exile it instead" (CR 614.1a), as Gloomshrieker says: an
## ExileInsteadOfDyingAbility, the lasting form of Malicious Malfunction's replacement. While
## its creature is on the battlefield, whatever would put that creature into a graveyard from
## there (CR 700.4) puts it into exile instead, and only that creature. It never died, so its
## "dies" abilities never trigger. Mourner is a 2/2 with "If this creature would die, exile it
## instead." and "When this creature dies, you gain 1 life."

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step


func test_destroyed_it_is_exiled_and_its_dies_ability_does_not_trigger() -> void:
	var engine: MmEngine = _hero_main([_mourner()], [Scenario.free_destroy("Murder")])
	var mourner: int = Scenario.permanent_named(engine, engine.hero().id, "Mourner")

	assert_eq(Scenario.cast_and_resolve(engine, "Murder", [MmReference.to_object(mourner)]), "")

	assert_ne(Scenario.card_in_exile(engine, engine.hero(), "Mourner"), -1)
	assert_eq(Scenario.card_in_graveyard(engine, engine.hero(), "Mourner"), -1)
	assert_eq(Scenario.triggers_of(engine, "Mourner"), 0, "CR 700.4: it never died.")


func test_sacrificed_it_is_exiled() -> void:
	var engine: MmEngine = _hero_main([], [Scenario.free_edict("Edict")], [_mourner()])

	assert_eq(Scenario.cast_and_resolve(engine, "Edict"), "")

	assert_ne(Scenario.card_in_exile(engine, engine.villain(), "Mourner"), -1)
	assert_eq(Scenario.card_in_graveyard(engine, engine.villain(), "Mourner"), -1)


func test_with_lethal_damage_it_is_exiled() -> void:
	var engine: MmEngine = _hero_main([_mourner()], [Scenario.free_shock("Shock", 2)])
	var mourner: int = Scenario.permanent_named(engine, engine.hero().id, "Mourner")

	assert_eq(Scenario.cast_and_resolve(engine, "Shock", [MmReference.to_object(mourner)]), "")

	assert_ne(Scenario.card_in_exile(engine, engine.hero(), "Mourner"), -1, "CR 704.5g.")


func test_with_zero_toughness_it_is_exiled() -> void:
	var husk: MmCardDefinition = Scenario.creature("Husk", 0, 0, [ExileInsteadOfDyingAbility.new()])
	var engine: MmEngine = _hero_main([], [husk])

	assert_eq(Scenario.cast_and_resolve(engine, "Husk"), "")

	assert_ne(Scenario.card_in_exile(engine, engine.hero(), "Husk"), -1, "CR 704.5f.")
	assert_eq(Scenario.card_in_graveyard(engine, engine.hero(), "Husk"), -1)


func test_another_creature_still_dies() -> void:
	var engine: MmEngine = _hero_main([_mourner(), Scenario.creature("Bear", 2, 2)], [Scenario.free_destroy("Murder")])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")

	assert_eq(Scenario.cast_and_resolve(engine, "Murder", [MmReference.to_object(bear)]), "")

	assert_ne(Scenario.card_in_graveyard(engine, engine.hero(), "Bear"), -1, "It says \"this creature\".")


func test_returned_to_hand_it_is_not_exiled() -> void:
	var engine: MmEngine = _hero_main([_mourner()], [Scenario.free_bounce("Bounce")])
	var mourner: int = Scenario.permanent_named(engine, engine.hero().id, "Mourner")

	assert_eq(Scenario.cast_and_resolve(engine, "Bounce", [MmReference.to_object(mourner)]), "")

	assert_eq(Scenario.card_in_exile(engine, engine.hero(), "Mourner"), -1, "Only dying is replaced.")


# --- Helpers ---------------------------------------------------------------------------


func _mourner() -> MmCardDefinition:
	return Scenario.creature("Mourner", 2, 2, [ExileInsteadOfDyingAbility.new(),
		Scenario.triggered(Scenario.dies(IsSourceFilter.new()), [Scenario.gain_life(1, Scenario.you())])])


## The Hero in their first main phase of Game Turn 3, [param hero_permanents] and
## [param villain_permanents] on the battlefield, holding [param hand].
func _hero_main(hero_permanents: Array[MmCardDefinition], hand: Array[MmCardDefinition],
		villain_permanents: Array[MmCardDefinition] = []) -> MmEngine:
	var no_cards: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(hero_permanents, villain_permanents, hand)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, hero_permanents, villain_permanents, hand, no_cards, 3,
		Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hand.")
	return engine
