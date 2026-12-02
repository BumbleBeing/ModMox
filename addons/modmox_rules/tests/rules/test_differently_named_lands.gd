extends GutTest
## "The number of differently named lands you control" is a DifferentlyNamedCountValue, as
## Fungal Colossus's "This spell costs {X} less to cast, where X is the number of differently
## named lands you control": each name among the lands is counted once, from their current
## characteristics (CR 201.2a), whatever their types.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Step := MmTurn.Step
const W: MmMana.Type = MmMana.Type.WHITE


func test_with_no_lands_it_is_zero() -> void:
	var engine: MmEngine = _hero_main([Scenario.free_land_fetch()])

	assert_eq(_hero_count(engine), 0)


func test_two_lands_with_one_name_are_counted_once() -> void:
	var engine: MmEngine = _hero_main([Scenario.free_land_fetch()])

	assert_eq(Scenario.fetch_lands(engine, ["Forest", "Forest", "Mountain"]), "")

	assert_eq(_hero_count(engine), 2, "Two Forests are one name.")


func test_each_name_is_counted_whatever_its_types() -> void:
	var engine: MmEngine = _hero_main([Scenario.free_land_fetch()])

	assert_eq(Scenario.fetch_lands(engine, ["Plains", "Plains Island", "Vault"]), "")

	assert_eq(_hero_count(engine), 3, "A Plains Island is not named Plains, and a Vault has a name of its own.")


func test_only_lands_you_control_are_counted() -> void:
	var engine: MmEngine = _hero_main([Scenario.free_land_fetch()])

	assert_eq(Scenario.fetch_lands(engine, ["Plains", "Island"]), "")

	var villains: MmEffectContext = MmEffectContext.new(engine.villain().id, 0)
	assert_eq(Scenario.differently_named_lands().evaluate(engine.game_state(), villains), 0,
		"The Hero's lands are not the Villain's.")
	assert_eq(_hero_count(engine), 2)


func _hero_count(engine: MmEngine) -> int:
	return Scenario.differently_named_lands().evaluate(engine.game_state(), MmEffectContext.new(engine.hero().id, 0))


## Stops in the Hero's precombat main phase of Game Turn 3 with [param hero_extras] in hand.
## Every land a free_land_fetch() may find is in the Hero's library: each basic, two more
## Forests, a Plains Island and a Vault with no land types.
func _hero_main(hero_extras: Array[MmCardDefinition]) -> MmEngine:
	var lands: Array[MmCardDefinition] = [Scenario.basic_land("Plains"), Scenario.basic_land("Island"),
		Scenario.basic_land("Swamp"), Scenario.basic_land("Mountain"), Scenario.basic_land("Forest"),
		Scenario.basic_land("Forest"), Scenario.basic_land("Forest"), Scenario.dual_land("Plains", "Island"),
		Scenario.mana_land("Vault", MmMana.Type.COLORLESS, 2)]
	var none: Array[MmCardDefinition] = []
	var setup: MmEncounterSetup = Scenario.combat_setup(none, none, hero_extras + lands)
	var engine: MmEngine = Scenario.permanents_ready_with(setup, none, none, hero_extras, none, 3, Step.PRECOMBAT_MAIN)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
