extends GutTest
## The card type Kindred (CR 308, engine ADR 0114): a Kindred card is also of another card
## type, and its subtypes are creature types (CR 308.3, 205.3d). Hunting Triad is a Kindred
## Sorcery — Elf.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const CardType := MmCardTypes.CardType


func test_a_kindred_sorcery_is_cast_as_a_sorcery_and_is_no_permanent() -> void:
	var engine: MmEngine = Scenario.hero_main([], [_triad()])
	assert_not_null(engine, "No seed gave the needed hand.")
	var triad: int = Scenario.card_in_hand(engine, engine.hero(), "Triad")
	var seen: MmCharacteristics = engine.game_state().characteristics_of(engine.game_state().object(triad))
	assert_false(seen.is_permanent())

	assert_eq(Scenario.cast_and_resolve(engine, "Triad"), "")

	assert_eq(Scenario.last_reason_into(engine, MmZone.Kind.GRAVEYARD), ZoneChangeEvent.Reason.RESOLVED)


func test_a_kindred_card_is_an_elf_card_wherever_it_is() -> void:
	var engine: MmEngine = Scenario.hero_main([], [_triad()])
	assert_not_null(engine, "No seed gave the needed hand.")
	assert_eq(Scenario.cast_and_resolve(engine, "Triad"), "")
	var in_graveyard: int = Scenario.card_in_graveyard(engine, engine.hero(), "Triad")

	var elf: HasSubtypeFilter = Scenario.has_subtype("Elf")

	assert_true(elf.matches(engine.game_state(), MmReference.to_object(in_graveyard), MmEffectContext.new(engine.hero().id, 0)))


func test_setting_card_types_keeps_creature_types_for_kindred_as_for_creature() -> void:
	# CR 205.1a, 205.3d: a creature type goes with Kindred as it does with Creature.
	for kept: bool in [true, false]:
		var characteristics: MmCharacteristics = MmCharacteristics.new()
		characteristics.card_types = [CardType.KINDRED, CardType.SORCERY]
		characteristics.subtypes = ["Elf"]
		var setting: SetCardTypesContinuousEffect = SetCardTypesContinuousEffect.new()
		var types: Array[MmCardTypes.CardType] = [CardType.ENCHANTMENT]
		if kept:
			types.push_front(CardType.KINDRED)
		setting.card_types = types

		setting.apply_to(characteristics, [])

		assert_eq(characteristics.subtypes, ["Elf"] if kept else [] as Array[String])


## A Kindred Sorcery — Elf costing {0}: "You gain 1 life."
func _triad() -> MmCardDefinition:
	var triad: MmCardDefinition = Scenario.sorcery("Triad", Scenario.mana_cost(0), [], [Scenario.gain_life(1, Scenario.you())])
	triad.card_types = [CardType.KINDRED, CardType.SORCERY]
	triad.subtypes = ["Elf"]
	return triad
