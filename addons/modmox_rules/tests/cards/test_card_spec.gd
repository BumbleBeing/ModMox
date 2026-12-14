extends GutTest
## Card Spec (ADR 0130): a Card Definition written as indented text, and read back.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const Type := MmMana.Type
## The files the tests here save, removed after each.
const SAVED: Array[String] = ["user://test_card_spec_soldier.tres", "user://test_card_spec_constant.tres"]


func after_each() -> void:
	for path: String in SAVED:
		DirAccess.remove_absolute(path)


func test_a_vanilla_creature_is_written_as_its_header_and_read_back_the_same() -> void:
	var bears: MmCardDefinition = Scenario.creature("Grizzly Bears", 2, 2, [], Scenario.mana_cost(1, [Type.GREEN]))
	bears.subtypes = ["Bear"]

	var text: String = CardSpec.write(bears)
	var spec: CardSpec = CardSpec.read(text)

	assert_eq(text, "\n".join([
		"name: Grizzly Bears",
		"mana_cost: {1}{G}",
		"types: Creature — Bear",
		"power: 2",
		"toughness: 2",
		"rarity: common",
		""]))
	assert_eq(spec.problems, [] as Array[String])
	assert_true(CardSpec.equal(spec.definition, bears))


func test_an_ability_names_its_parts_by_short_class_names_and_writes_every_choice() -> void:
	# Elvish Visionary: "When this creature enters, draw a card." Origin and whose are at
	# their defaults and are written all the same.
	var draw: MmEffect = Scenario.draw_cards(1, YouSelection.new())
	var visionary: MmCardDefinition = Scenario.creature("Elvish Visionary", 1, 1,
		[Scenario.triggered(Scenario.enters(IsSourceFilter.new()), [draw])], Scenario.mana_cost(1, [Type.GREEN]))
	visionary.subtypes = ["Elf", "Shaman"]

	var text: String = CardSpec.write(visionary)

	assert_eq(text, "\n".join([
		"name: Elvish Visionary",
		"mana_cost: {1}{G}",
		"types: Creature — Elf Shaman",
		"power: 1",
		"toughness: 1",
		"rarity: common",
		"",
		"ability: Triggered",
		"  trigger: ZoneChange",
		"    origin: any",
		"    destination: battlefield",
		"    filter: IsSource",
		"    whose: any",
		"  effect: DrawCards",
		"    amount: 1",
		"    players: You",
		""]))
	assert_true(CardSpec.equal(CardSpec.read(text).definition, visionary))


func test_a_name_of_more_than_one_word_is_written_as_one() -> void:
	var tap_to_draw: ActivatedAbility = Scenario.activated(Scenario.mana_cost(1), [TapCost.new()],
		[Scenario.draw_cards(1, YouSelection.new())])
	tap_to_draw.is_once_each_turn = true
	var adept: MmCardDefinition = Scenario.creature("Adept", 0, 0,
		[Scenario.enters_with_counters(Scenario.constant(2)), tap_to_draw])

	var text: String = CardSpec.write(adept)

	assert_string_contains(text, "\n".join([
		"ability: EntersWithCounters",
		"  kind: plus_one_plus_one",
		"  amount: 2",
		"",
		"ability: Activated",
		"  mana_cost: {1}",
		"  cost: Tap",
		"  effect: DrawCards",
		"    amount: 1",
		"    players: You",
		"  once_each_turn: yes",
		""]))
	assert_true(CardSpec.equal(CardSpec.read(text).definition, adept))


func test_a_script_is_written_as_its_class_name_and_a_list_repeats_its_singular_key() -> void:
	var watcher: MmCardDefinition = Scenario.creature("Watcher", 1, 1, [Scenario.triggered(
		Scenario.enters(Scenario.creatures_with(FlyingAbility)), [Scenario.draw_cards(1, YouSelection.new())])])

	var text: String = CardSpec.write(watcher)

	assert_string_contains(text, "\n".join([
		"    filter: AllOf",
		"      filter: HasCardType",
		"        card_type: creature",
		"      filter: HasAbility",
		"        ability_kind: FlyingAbility",
		""]))
	assert_true(CardSpec.equal(CardSpec.read(text).definition, watcher))


func test_supertypes_card_types_and_subtypes_share_one_type_line() -> void:
	var druid: MmCardDefinition = Scenario.creature("Druid", 2, 2)
	druid.supertypes = [MmCardTypes.Supertype.LEGENDARY]
	druid.subtypes = ["Elf", "Druid"]
	var forest: MmCardDefinition = Scenario.basic_land("Forest")

	assert_string_contains(CardSpec.write(druid), "\ntypes: Legendary Creature — Elf Druid\n")
	assert_eq(CardSpec.write(forest), "name: Forest\ntypes: Basic Land — Forest\nrarity: common\n",
		"A land has no mana cost, and no power or toughness to write.")
	assert_true(CardSpec.equal(CardSpec.read(CardSpec.write(druid)).definition, druid))
	assert_true(CardSpec.equal(CardSpec.read(CardSpec.write(forest)).definition, forest))


func test_a_card_with_no_types_has_no_type_line() -> void:
	# An Emblem or a Potion: abilities and nothing else (ADR 0011, ADR 0036).
	var emblem: MmCardDefinition = Scenario.vanilla("Boon")
	emblem.abilities = [Scenario.activated(Scenario.mana_cost(0), [], [Scenario.draw_cards(1, YouSelection.new())])]

	var text: String = CardSpec.write(emblem)

	assert_false(text.contains("types"), text)
	assert_true(CardSpec.equal(CardSpec.read(text).definition, emblem))


func test_a_subtype_of_two_words_puts_each_kind_of_type_on_its_own_line() -> void:
	var doctor: MmCardDefinition = Scenario.creature("Doctor", 3, 3)
	doctor.subtypes = ["Time Lord", "Doctor"]

	var text: String = CardSpec.write(doctor)

	assert_string_contains(text, "\ncard_types: creature\nsubtypes: Time Lord, Doctor\n")
	assert_eq(CardSpec.read(text).definition.subtypes, ["Time Lord", "Doctor"] as Array[String])


func test_an_adventure_is_written_inside_its_card() -> void:
	var guide: MmCardDefinition = Scenario.adventurer(Scenario.mana_cost(1, [Type.WHITE]), Scenario.mana_cost(1))

	var text: String = CardSpec.write(guide)

	assert_string_contains(text, "\nadventure:\n  name: Gift\n  mana_cost: {1}\n  types: Sorcery — Adventure\n")
	assert_true(CardSpec.equal(CardSpec.read(text).definition, guide))


func test_a_part_in_a_file_of_its_own_is_written_as_its_path_and_read_as_that_file() -> void:
	# ADR 0044: a Token Definition is a file of its own, which every card that makes it shares.
	var path: String = "user://test_card_spec_soldier.tres"
	assert_eq(ResourceSaver.save(Scenario.token(1, 1, [MmCardTypes.CardColor.WHITE], ["Soldier"]), path), OK)
	var soldier: MmCardDefinition = load(path)
	var call: MmCardDefinition = Scenario.instant("Call", Scenario.mana_cost(0), [], [Scenario.create_tokens(soldier, 2)])

	var text: String = CardSpec.write(call)
	var read_call: MmCardDefinition = CardSpec.read(text).definition

	assert_string_contains(text, "\n    token: user://test_card_spec_soldier.tres\n")
	var made: CreateTokenEffect = (read_call.abilities[0] as SpellAbility).effects[0] as CreateTokenEffect
	assert_same(made.token, soldier)


func test_parts_a_setter_builds_are_left_unsaid_and_built_again_on_reading() -> void:
	# Reconfigure is authored with its cost and its half alone (ReconfigureAbility).
	var sash: MmCardDefinition = Scenario.sash("Sash", 1)

	var text: String = CardSpec.write(sash)

	assert_string_contains(text, "\n".join([
		"ability: Reconfigure",
		"  mana_cost: {0}",
		"",
		"ability: Reconfigure",
		"  unattaches: yes",
		"  mana_cost: {0}",
		""]))
	assert_true(CardSpec.equal(CardSpec.read(text).definition, sash))


func test_a_field_the_part_does_not_have_is_named_with_the_fields_it_does_have() -> void:
	var spec: CardSpec = CardSpec.read(_shock("    amont: 2"))

	assert_null(spec.definition)
	assert_eq(spec.problems, ["line 8: DealDamage has no field \"amont\". Its fields are: amount, recipients, "
		+ "source, each_source, divided"] as Array[String])


func test_a_class_that_does_not_fill_the_slot_suggests_the_nearest_that_do() -> void:
	var spec: CardSpec = CardSpec.read(_shock("    amount: 2").replace("effect: DealDamage", "effect: DealDamages"))

	assert_eq(spec.problems.size(), 1)
	assert_string_starts_with(spec.problems[0], "line 7: there is no effect called \"DealDamages\". Did you mean DealDamage")


func test_a_name_of_more_than_one_word_written_with_spaces_is_refused_with_its_joined_form() -> void:
	var text: String = "\n".join(["name: Adept", "rarity: common", "", "ability: EntersWithCounters", "  kind: plus one plus one",
		"  amount: 2", "", "ability: Activated", "  once each turn: yes"])

	var spec: CardSpec = CardSpec.read(text)

	assert_eq(spec.problems, [
		"line 5: write \"plus one plus one\" as plus_one_plus_one: a name of more than one word is written as one, "
			+ "joined by underscores",
		"line 9: write \"once each turn\" as once_each_turn: a name of more than one word is written as one, "
			+ "joined by underscores"] as Array[String])


func test_a_choice_that_is_not_one_lists_the_choices() -> void:
	var spec: CardSpec = CardSpec.read("name: Adept\nrarity: common\nability: EntersWithCounters\n  kind: plus\n")

	assert_eq(spec.problems, ["line 4: \"kind\" is one of: plus_one_plus_one, minus_one_minus_one, stun; not \"plus\""] as Array[String])


func test_mistakes_in_the_header_are_named_by_line() -> void:
	var spec: CardSpec = CardSpec.read("\n".join(["name: Bolt", "mana_cost: {Q}", "types: Instnt", "rarity: common"]))

	assert_eq(spec.problems.size(), 2)
	assert_eq(spec.problems[0], "line 2: {Q} is not a mana symbol (use {2}, {X}, {W}, {U}, {B}, {R}, {G}, {C} or {W/U})")
	assert_string_starts_with(spec.problems[1], "line 3: \"Instnt\" is not a card type or supertype (card types: ")


func test_a_card_needs_a_name_and_lines_indented_by_two_spaces() -> void:
	assert_eq(CardSpec.read("types: Instant\nrarity: common\n").problems, ["line 1: a card needs a name"] as Array[String])
	assert_eq(CardSpec.read("name: Bolt\nrarity: common\nability: Spell\n\teffect: DealDamage\n").problems,
		["line 4: indent with spaces, not tabs"] as Array[String])
	assert_eq(CardSpec.read("name: Bolt\nrarity: common\nability: Spell\n   effect: DealDamage\n").problems,
		["line 4: indent by two spaces at a time"] as Array[String])


func test_a_link_to_no_file_or_to_a_file_of_another_kind_is_refused() -> void:
	var counter_path: String = "user://test_card_spec_constant.tres"
	assert_eq(ResourceSaver.save(Scenario.constant(2), counter_path), OK)
	var call: String = "\n".join(["name: Call", "types: Instant", "rarity: common", "ability: Spell", "  effect: CreateToken",
		"    token: %s"])

	assert_eq(CardSpec.read(call % "user://test_card_spec_no_such_token.tres").problems,
		["line 6: there is no file user://test_card_spec_no_such_token.tres"] as Array[String])
	assert_eq(CardSpec.read(call % counter_path).problems,
		["line 6: user://test_card_spec_constant.tres is not a card definition"] as Array[String])


func test_a_comment_runs_from_a_hash_to_the_end_of_its_line_and_quoted_text_keeps_one() -> void:
	var text: String = "\n".join(["name: \"Ashes # Dust\"  # its name keeps the hash", "types: Instant # a spell", "rarity: common"])

	var spec: CardSpec = CardSpec.read(text)

	assert_eq(spec.problems, [] as Array[String])
	assert_eq(spec.definition.name, "Ashes # Dust")
	assert_string_contains(CardSpec.write(spec.definition), "name: \"Ashes # Dust\"\n")


## Shock, "Shock deals 2 damage to any target.", with [param amount_line] as its amount.
func _shock(amount_line: String) -> String:
	return "\n".join(["name: Shock", "mana_cost: {R}", "types: Instant", "rarity: common", "", "ability: Spell", "  effect: DealDamage",
		amount_line, "    recipients: Target", ""])


func test_a_part_that_leaves_out_a_choice_is_refused_with_the_choices_it_has() -> void:
	# ADR 0130: every choice is written, so none is left to a default a reader cannot see.
	var text: String = "\n".join(["name: Visionary", "rarity: common", "", "ability: Triggered",
		"  trigger: ZoneChange", "    origin: any", "    destination: battlefield", "    filter: IsSource",
		"  effect: DrawCards", "    amount: 1", "    players: You", ""])

	var spec: CardSpec = CardSpec.read(text)

	assert_null(spec.definition)
	assert_eq(spec.problems, ["line 5: ZoneChange leaves out \"whose\", one of: any, you, opponent. "
		+ "Every choice is written"] as Array[String])


func test_a_card_that_leaves_out_its_rarity_is_refused() -> void:
	var spec: CardSpec = CardSpec.read("name: Bolt\ntypes: Instant\n")

	assert_eq(spec.problems, ["line 1: The card leaves out \"rarity\", one of: common, uncommon, rare, mythic, "
		+ "power_nine. Every choice is written"] as Array[String])


func test_a_part_in_a_slot_of_many_kinds_that_names_no_kind_is_refused() -> void:
	# An effect, a filter or an ability is always one kind of it; a target is only ever a target.
	var text: String = "\n".join(["name: Bolt", "types: Instant", "rarity: common", "", "ability: Spell",
		"  target:", "    filter:", "    among: players_and_permanents", "  effect:", "    amount: 3", ""])

	assert_eq(CardSpec.read(text).problems, ["line 7: \"filter:\" names no kind of filter",
		"line 9: \"effect:\" names no kind of effect"] as Array[String])


func test_an_empty_mana_cost_or_list_item_is_refused_since_none_says_there_is_none() -> void:
	var text: String = "\n".join(["name: Spiders", "mana_cost:", "card_types: creature", "subtypes: Giant, , Spider",
		"power: 1", "toughness: 1", "rarity: common", ""])

	assert_eq(CardSpec.read(text).problems, ["line 2: a mana cost is written in braces, as {1}{W}, or as none when there is none",
		"line 4: \"subtypes\" has an empty item; an empty list is none"] as Array[String])


func test_an_adventure_needs_a_name_as_its_card_does() -> void:
	var text: String = "\n".join(["name: Giant", "types: Creature", "power: 1", "toughness: 1", "rarity: common",
		"adventure:", "  types: Sorcery", "  rarity: common", ""])

	assert_eq(CardSpec.read(text).problems, ["line 6: a card needs a name"] as Array[String])


func test_text_with_quotes_commas_hashes_and_backslashes_is_written_and_read_back_as_it_was() -> void:
	var odd: MmCardDefinition = Scenario.instant("Say \"hi\", # once \\", Scenario.mana_cost(1), [], [])
	odd.subtypes = [" Lead", "none", "a, b", "5\" tall", "a\", b", "back\\", "#tag", "tab\t#x"]
	var text: String = CardSpec.write(odd)
	var lines: PackedStringArray = text.split("\n")
	lines[0] += "  # a comment after a closing quote"

	var spec: CardSpec = CardSpec.read("\n".join(lines))

	assert_eq(spec.problems, [] as Array[String])
	assert_eq(spec.definition.name, odd.name)
	assert_eq(spec.definition.subtypes, odd.subtypes)
