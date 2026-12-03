extends GutTest
## A creature with "{T}: Add one mana of any of this creature's colors", as the Mod Druidic
## gives (engine ADR 0072's addendum): the payment planner counts it as a source of each of
## its colors as they are now, and a colorless one as a source of none.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Type := MmMana.Type
const CardColor := MmCardTypes.CardColor
const NO_CARDS: Array[MmCardDefinition] = []


func test_a_green_and_white_druid_is_counted_as_white_or_green_mana() -> void:
	var engine: MmEngine = Scenario.hero_main([Scenario.druid("Druid", [CardColor.GREEN, CardColor.WHITE])], NO_CARDS)
	assert_not_null(engine, "No seed gave the needed hand.")
	var druid: MmGameObject = engine.game_state().object(Scenario.permanent_named(engine, engine.hero().id, "Druid"))

	var source: AiManaSource = AiManaSource.of_object(engine.game_state(), druid, 0)

	assert_eq(source.left_types, AiManaSupply.set_of(Type.WHITE) | AiManaSupply.set_of(Type.GREEN))
	assert_eq(source.left_units, 1)


func test_a_colorless_druid_is_counted_as_no_mana() -> void:
	var engine: MmEngine = Scenario.hero_main([Scenario.druid("Druid", [])], NO_CARDS)
	assert_not_null(engine, "No seed gave the needed hand.")
	var druid: MmGameObject = engine.game_state().object(Scenario.permanent_named(engine, engine.hero().id, "Druid"))

	var source: AiManaSource = AiManaSource.of_object(engine.game_state(), druid, 0)

	assert_true(source == null or source.left_types == 0, "CR 106.5: it adds no mana.")
