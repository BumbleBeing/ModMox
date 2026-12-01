extends GutTest
## An effect that sets an object's name, as Witness Protection's "Enchanted creature ... is a
## green and white Citizen creature with base power and toughness 1/1 named Legitimate
## Businessperson." CR 613 gives a name no layer, so it is set in layer 3, before anything in
## a later layer reads it (engine ADR 0018's second addendum). "Originally named" reads the
## Original, which no effect changes (ADR 0004); the legend rule reads the name it has now.
## Witness is an Aura costing {0} with that ability.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")

const BUSINESSPERSON: String = "Legitimate Businessperson"


func test_it_is_named_so_while_the_aura_is_attached() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2)], [Scenario.witness()])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")

	assert_eq(Scenario.cast_and_resolve(engine, "Witness", [MmReference.to_object(bear)]), "")

	assert_eq(Scenario.now(engine, bear).name, BUSINESSPERSON)
	assert_eq(Scenario.now(engine, bear).subtypes, ["Citizen"] as Array[String])
	assert_eq(Scenario.now(engine, bear).colors, [MmCardTypes.CardColor.WHITE, MmCardTypes.CardColor.GREEN] as Array[MmCardTypes.CardColor])


func test_once_the_aura_is_gone_it_has_its_own_name_again() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2)], [Scenario.witness(), Scenario.free_disenchant("Disenchant")])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	assert_eq(Scenario.cast_and_resolve(engine, "Witness", [MmReference.to_object(bear)]), "")
	var witness: int = Scenario.permanent_named(engine, engine.hero().id, "Witness")

	assert_eq(Scenario.cast_and_resolve(engine, "Disenchant", [MmReference.to_object(witness)]), "")

	assert_eq(Scenario.now(engine, bear).name, "Bear")


func test_it_is_still_originally_named_what_it_was() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2)], [Scenario.witness()])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	assert_eq(Scenario.cast_and_resolve(engine, "Witness", [MmReference.to_object(bear)]), "")

	var context: MmEffectContext = MmEffectContext.new(engine.hero().id, bear)

	assert_true(Scenario.named("Bear").matches(engine.game_state(), MmReference.to_object(bear), context), "ADR 0004")
	assert_false(Scenario.named(BUSINESSPERSON).matches(engine.game_state(), MmReference.to_object(bear), context))


func test_two_legends_given_the_same_name_meet_the_legend_rule() -> void:
	# CR 704.5j: legendary permanents with the same name, whatever named them so.
	var engine: MmEngine = _hero_main([Scenario.legend("First Legend"), Scenario.legend("Second Legend")],
		[Scenario.witness("Witness"), Scenario.witness("Protection")])
	var first: int = Scenario.permanent_named(engine, engine.hero().id, "First Legend")
	var second: int = Scenario.permanent_named(engine, engine.hero().id, "Second Legend")
	assert_eq(Scenario.cast_and_resolve(engine, "Witness", [MmReference.to_object(first)]), "")

	Scenario.cast_and_resolve(engine, "Protection", [MmReference.to_object(second)])

	var decision: ChooseLegendToKeepDecision = engine.pending_decision() as ChooseLegendToKeepDecision
	assert_not_null(decision, "Both are legendary, and both are named Legitimate Businessperson.")
	assert_eq(decision.legend_name, BUSINESSPERSON)
	assert_eq(decision.candidate_ids, [first, second] as Array[int])


func _hero_main(hero_permanents: Array[MmCardDefinition], hero_extras: Array[MmCardDefinition]) -> MmEngine:
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hero_extras)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
