extends GutTest
## Effects that set an object's card types (layer 4, CR 205.1a) and its colors (layer 5,
## CR 105.3), as Eaten by Piranhas's "Enchanted creature loses all abilities and is a black
## Skeleton creature with base power and toughness 1/1. (It loses all other colors, card
## types, and creature types.)" The new ones replace every one it had. Supertypes are not card
## types, so a legendary creature stays legendary, and a subtype goes with the card type it
## belongs to. Piranhas is an Aura costing {0} with that ability.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const CardType := MmCardTypes.CardType
const CardColor := MmCardTypes.CardColor


func test_an_enchanted_artifact_creature_is_a_skeleton_creature_alone() -> void:
	var engine: MmEngine = _hero_main([Scenario.sash()], [Scenario.piranhas()])
	var sash: int = Scenario.permanent_named(engine, engine.hero().id, "Sash")

	assert_eq(Scenario.cast_and_resolve(engine, "Piranhas", [MmReference.to_object(sash)]), "")

	var now: MmCharacteristics = Scenario.now(engine, sash)
	assert_eq(now.card_types, [CardType.CREATURE] as Array[CardType], "CR 205.1a: no longer an artifact.")
	assert_eq(now.subtypes, ["Skeleton"] as Array[String], "Equipment is an artifact type, so it goes with the artifact.")
	assert_true(now.abilities.is_empty())
	assert_eq([now.power, now.toughness], [1, 1])


func test_a_legendary_creature_stays_legendary() -> void:
	var lord: MmCardDefinition = Scenario.typed_creature("Lord", 4, 4, ["Human", "Noble"])
	lord.supertypes = [MmCardTypes.Supertype.LEGENDARY]
	var engine: MmEngine = _hero_main([lord], [Scenario.piranhas()])
	var lord_id: int = Scenario.permanent_named(engine, engine.hero().id, "Lord")

	assert_eq(Scenario.cast_and_resolve(engine, "Piranhas", [MmReference.to_object(lord_id)]), "")

	var now: MmCharacteristics = Scenario.now(engine, lord_id)
	assert_true(now.has_supertype(MmCardTypes.Supertype.LEGENDARY), "CR 205.4: a supertype is not a card type.")
	assert_eq(now.subtypes, ["Skeleton"] as Array[String])


func test_it_is_black_and_no_other_color() -> void:
	var dryad: MmCardDefinition = Scenario.creature("Dryad", 2, 2)
	dryad.color_indicator = [CardColor.WHITE, CardColor.GREEN]
	var engine: MmEngine = _hero_main([dryad], [Scenario.piranhas()])
	var dryad_id: int = Scenario.permanent_named(engine, engine.hero().id, "Dryad")
	assert_eq(Scenario.now(engine, dryad_id).colors, [CardColor.WHITE, CardColor.GREEN] as Array[CardColor])

	assert_eq(Scenario.cast_and_resolve(engine, "Piranhas", [MmReference.to_object(dryad_id)]), "")

	assert_eq(Scenario.now(engine, dryad_id).colors, [CardColor.BLACK] as Array[CardColor], "CR 105.3")


func test_a_colorless_creature_becomes_black() -> void:
	var engine: MmEngine = _hero_main([Scenario.creature("Golem", 3, 3)], [Scenario.piranhas()])
	var golem: int = Scenario.permanent_named(engine, engine.hero().id, "Golem")

	assert_eq(Scenario.cast_and_resolve(engine, "Piranhas", [MmReference.to_object(golem)]), "")

	assert_eq(Scenario.now(engine, golem).colors, [CardColor.BLACK] as Array[CardColor])


func test_a_counter_on_it_still_counts() -> void:
	# CR 613.4c: counters apply after its base power and toughness are set.
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2)],
		[Scenario.piranhas(), Scenario.free_counters("Grow", MmCounter.Kind.PLUS_ONE_PLUS_ONE, 1)])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")
	assert_eq(Scenario.cast_and_resolve(engine, "Grow", [MmReference.to_object(bear)]), "")

	assert_eq(Scenario.cast_and_resolve(engine, "Piranhas", [MmReference.to_object(bear)]), "")

	assert_eq(Scenario.pt(engine, bear), [2, 2] as Array[int])


func test_once_the_aura_is_gone_it_is_what_it_was() -> void:
	var engine: MmEngine = _hero_main([Scenario.sash()], [Scenario.piranhas(), Scenario.free_disenchant("Disenchant")])
	var sash: int = Scenario.permanent_named(engine, engine.hero().id, "Sash")
	assert_eq(Scenario.cast_and_resolve(engine, "Piranhas", [MmReference.to_object(sash)]), "")
	var piranhas: int = Scenario.permanent_named(engine, engine.hero().id, "Piranhas")

	assert_eq(Scenario.cast_and_resolve(engine, "Disenchant", [MmReference.to_object(piranhas)]), "")

	var now: MmCharacteristics = Scenario.now(engine, sash)
	assert_eq(now.card_types, [CardType.ARTIFACT, CardType.CREATURE] as Array[CardType])
	assert_eq(now.subtypes, ["Equipment", "Cat"] as Array[String])
	assert_true(now.colors.is_empty())


func test_the_later_of_two_color_setting_effects_wins() -> void:
	# CR 613.7: within layer 5, in timestamp order.
	var engine: MmEngine = _hero_main([Scenario.creature("Bear", 2, 2)], [
		Scenario.creature_spell_until_end_of_turn("Paint Red", Scenario.set_colors([CardColor.RED], Scenario.targeted(0))),
		Scenario.creature_spell_until_end_of_turn("Paint Blue", Scenario.set_colors([CardColor.BLUE], Scenario.targeted(0)))])
	var bear: int = Scenario.permanent_named(engine, engine.hero().id, "Bear")

	assert_eq(Scenario.cast_and_resolve(engine, "Paint Red", [MmReference.to_object(bear)]), "")
	assert_eq(Scenario.cast_and_resolve(engine, "Paint Blue", [MmReference.to_object(bear)]), "")

	assert_eq(Scenario.now(engine, bear).colors, [CardColor.BLUE] as Array[CardColor])


func _hero_main(hero_permanents: Array[MmCardDefinition], hero_extras: Array[MmCardDefinition]) -> MmEngine:
	var engine: MmEngine = Scenario.hero_main(hero_permanents, hero_extras)
	assert_not_null(engine, "No seed gave the needed hands.")
	return engine
