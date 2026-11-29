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


func test_a_spell_costs_one_generic_mana_less_for_each_name() -> void:
	# Fungal Colossus's (CR 601.2f, ADR 0050).
	var engine: MmEngine = _hero_main([Scenario.free_land_fetch(), _colossus()])
	assert_eq(Scenario.fetch_lands(engine, ["Plains", "Island", "Forest", "Forest"]), "")
	var colossus: int = Scenario.card_in_hand(engine, engine.hero(), "Colossus")
	assert_eq(engine.game_state().characteristics_of(engine.game_state().object(colossus)).mana_value(), 7,
		"CR 202.3: only the mana cost counts.")

	engine.submit(Scenario.cast_index(engine.pending_decision() as PriorityDecision, colossus))

	var payment: PayManaDecision = engine.pending_decision() as PayManaDecision
	assert_not_null(payment)
	assert_eq([payment.remaining_generic, payment.remaining_symbols], [3, [W]], "Three names take {3} off {6}{W}.")


## A 5/5 costing {6}{W} with "This spell costs {X} less to cast, where X is the number of
## differently named lands you control."
func _colossus() -> MmCardDefinition:
	return Scenario.creature("Colossus", 5, 5, [Scenario.cost_reduction(Scenario.differently_named_lands())],
		Scenario.mana_cost(6, [W]))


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
