extends GutTest
## The card tool reads a card's printed characteristics from its Oracle Data, and names what
## it cannot read rather than guessing (ADR 0040).

const CardType := MmCardTypes.CardType
const Supertype := MmCardTypes.Supertype
const Rarity := MmCardDefinition.Rarity


func test_a_mana_cost_is_its_generic_amount_and_its_colored_symbols() -> void:
	var reading: OracleReading = _reading({"mana_cost": "{2}{U}{U}"})

	assert_eq(reading.definition.mana_cost.generic, 2)
	assert_eq(reading.definition.mana_cost.symbols, [MmMana.Type.BLUE, MmMana.Type.BLUE] as Array[MmMana.Type])
	assert_eq(reading.refusals, PackedStringArray())


func test_c_is_the_colorless_symbol() -> void:
	var reading: OracleReading = _reading({"mana_cost": "{C}"})

	assert_eq(reading.definition.mana_cost.generic, 0)
	assert_eq(reading.definition.mana_cost.symbols, [MmMana.Type.COLORLESS] as Array[MmMana.Type])


func test_a_two_color_hybrid_symbol_is_read_as_its_two_halves() -> void:
	var reading: OracleReading = _reading({"mana_cost": "{4}{B/R}"})

	assert_eq(reading.definition.mana_cost.generic, 4)
	assert_eq(reading.definition.mana_cost.symbols, [] as Array[MmMana.Type])
	assert_eq(reading.definition.mana_cost.hybrid_symbols, [Vector2i(MmMana.Type.BLACK, MmMana.Type.RED)] as Array[Vector2i],
		"CR 107.4e, engine ADR 0077.")
	assert_eq(reading.refusals, PackedStringArray())


func test_an_adventure_card_is_read_as_its_creature_with_its_adventure() -> void:
	var reading: OracleReading = _reading({"name": "Faerie Guidemother // Gift of the Fae", "layout": "adventure",
		"power": "1", "toughness": "1", "card_faces": [
			{"name": "Faerie Guidemother", "mana_cost": "{W}", "type_line": "Creature — Faerie", "oracle_text": "Flying"},
			{"name": "Gift of the Fae", "mana_cost": "{1}{W}", "type_line": "Sorcery — Adventure",
				"oracle_text": "Target creature gets +2/+1 and gains flying until end of turn."},
		]})

	assert_eq(reading.refusals, PackedStringArray())
	var creature: MmCardDefinition = reading.definition
	assert_eq([creature.name, creature.mana_cost.describe(), creature.card_types, creature.subtypes, creature.power, creature.toughness],
		["Faerie Guidemother", "{W}", [CardType.CREATURE], ["Faerie"], 1, 1])
	assert_eq(reading.file_name, "faerie_guidemother", "Named for its creature, as Content calls it.")
	var adventure: MmCardDefinition = creature.adventure
	assert_not_null(adventure, "Engine ADR 0078.")
	assert_eq([adventure.name, adventure.mana_cost.describe(), adventure.card_types, adventure.subtypes],
		["Gift of the Fae", "{1}{W}", [CardType.SORCERY], ["Adventure"]])


func test_a_cost_of_zero_is_not_no_cost() -> void:
	# CR 202.1b: a card with no mana cost is different from one that costs {0}.
	var reading: OracleReading = _reading({"mana_cost": "{0}"})

	assert_not_null(reading.definition.mana_cost)
	assert_eq(reading.definition.mana_cost.mana_value(), 0)


func test_a_card_with_no_mana_cost_has_none() -> void:
	var reading: OracleReading = _reading({"mana_cost": "", "type_line": "Land"})

	assert_null(reading.definition.mana_cost)
	assert_eq(reading.refusals, PackedStringArray())


func test_x_is_read_as_an_x_symbol() -> void:
	# CR 107.3, engine ADR 0076.
	var hydra: OracleReading = _reading({"mana_cost": "{X}{W}"})
	var double: OracleReading = _reading({"mana_cost": "{X}{X}{2}{R}"})

	assert_eq(hydra.refusals, PackedStringArray())
	assert_eq(hydra.definition.mana_cost.x_count, 1)
	assert_eq(hydra.definition.mana_cost.describe(), "{X}{W}")
	assert_eq(double.definition.mana_cost.x_count, 2)
	assert_eq(double.definition.mana_cost.generic, 2)
	assert_eq(double.definition.mana_cost.describe(), "{X}{X}{2}{R}")


func test_a_type_line_gives_supertypes_card_types_and_subtypes() -> void:
	var definition: MmCardDefinition = _reading({"type_line": "Legendary Creature — Human Wizard"}).definition

	assert_eq(definition.supertypes, [Supertype.LEGENDARY])
	assert_eq(definition.card_types, [CardType.CREATURE])
	assert_eq(definition.subtypes, ["Human", "Wizard"])


func test_a_card_may_have_two_card_types() -> void:
	var definition: MmCardDefinition = _reading({"type_line": "Artifact Creature — Golem"}).definition

	assert_eq(definition.card_types, [CardType.ARTIFACT, CardType.CREATURE])
	assert_eq(definition.subtypes, ["Golem"])


func test_a_basic_land_is_basic_and_of_its_land_type() -> void:
	var reading: OracleReading = _reading({"name": "Forest", "type_line": "Basic Land — Forest", "mana_cost": ""})

	assert_eq(reading.definition.supertypes, [Supertype.BASIC])
	assert_eq(reading.definition.card_types, [CardType.LAND])
	assert_eq(reading.definition.subtypes, ["Forest"])


func test_a_card_with_no_subtypes_has_none() -> void:
	var definition: MmCardDefinition = _reading({"type_line": "Instant"}).definition

	assert_eq(definition.card_types, [CardType.INSTANT])
	assert_eq(definition.subtypes, [])


func test_a_kindred_card_is_kindred_and_of_its_other_card_type_with_its_creature_types() -> void:
	# CR 308, engine ADR 0114: Hunting Triad's "Kindred Sorcery — Elf".
	var reading: OracleReading = _reading({"type_line": "Kindred Sorcery — Elf"})

	assert_eq(reading.refusals.size(), 0)
	assert_eq(reading.definition.card_types, [CardType.KINDRED, CardType.SORCERY])
	assert_eq(reading.definition.subtypes, ["Elf"])


func test_power_and_toughness_are_read_as_numbers() -> void:
	var definition: MmCardDefinition = _reading({"power": "4", "toughness": "5"}).definition

	assert_eq([definition.power, definition.toughness], [4, 5])


func test_a_star_power_is_left_to_a_characteristic_defining_ability() -> void:
	# CR 604.3: a "*" power or toughness is defined by an ability, which is written in the
	# session that adds the card.
	var reading: OracleReading = _reading({"power": "*", "toughness": "1+*"})

	assert_eq([reading.definition.power, reading.definition.toughness], [0, 0])
	assert_eq(reading.refusals.size(), 2, "One for each.")


func test_a_card_with_no_power_has_none() -> void:
	var source: Dictionary = _vanilla()
	source.erase("power")
	source.erase("toughness")
	source["type_line"] = "Instant"

	var reading: OracleReading = OracleReading.of(source)

	assert_eq([reading.definition.power, reading.definition.toughness], [0, 0])
	assert_eq(reading.refusals, PackedStringArray())


func test_a_card_read_from_oracle_data_has_its_characteristics_and_no_abilities() -> void:
	var reading: OracleReading = OracleReading.of({
		"name": "Serra Angel", "mana_cost": "{3}{W}{W}", "type_line": "Creature — Angel",
		"power": "4", "toughness": "4", "oracle_text": "Flying, vigilance",
		"rarity": "uncommon", "set_name": "Limited Edition Alpha",
	})

	assert_eq(reading.definition.name, "Serra Angel")
	assert_eq(reading.definition.mana_cost.generic, 3)
	assert_eq(reading.definition.mana_cost.symbols, [MmMana.Type.WHITE, MmMana.Type.WHITE] as Array[MmMana.Type])
	assert_eq(reading.definition.card_types, [CardType.CREATURE])
	assert_eq(reading.definition.subtypes, ["Angel"])
	assert_eq([reading.definition.power, reading.definition.toughness], [4, 4])
	assert_eq(reading.definition.rarity, Rarity.UNCOMMON)
	assert_eq(reading.definition.abilities, [], "Abilities are composed in the session.")
	assert_eq(reading.folder, "alpha")
	assert_eq(reading.file_name, "serra_angel")
	assert_eq(reading.refusals, PackedStringArray())


## A vanilla 2/2 Bear's Oracle Data with [param changes] made to it.
func _reading(changes: Dictionary) -> OracleReading:
	var source: Dictionary = _vanilla()
	source.merge(changes, true)
	return OracleReading.of(source)


func _vanilla() -> Dictionary:
	return {
		"name": "Test Bears", "mana_cost": "{1}{G}", "type_line": "Creature — Bear",
		"power": "2", "toughness": "2", "oracle_text": "", "rarity": "common",
		"set_name": "Limited Edition Alpha",
	}
