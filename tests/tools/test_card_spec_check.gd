extends GutTest
## The card tool's check (engine ADR 0130): a person writing a Card Spec by hand runs it after
## every edit, and sees the card's rules text, the text the game shows, or each problem that
## kept the file from being read, with the file and its line.

const BOLT: String = "res://content/cards/alpha/lightning_bolt.card"
const LANTERN: String = "res://content/cards/commander_legends_battle_for_baldurs_gate/ghost_lantern.card"
const BIG_GULP: String = "res://content/potions/big_gulp.card"
const ELECTROMANCERS_BOON: String = "res://content/emblems/electromancers_boon.card"
## Where a hand-written card is said to be; nothing is read from there.
const HAND_WRITTEN: String = "res://content/cards/alpha/test_bolt.card"
## A hand-written card with two mistakes: a rarity there is not, on line 4, and an effect
## misspelled, on line 7.
const WITH_MISTAKES: String = "name: Test Bolt\nmana_cost: {R}\ntypes: Instant\nrarity: sometimes\n\nability: Spell\n  effect: DealDamag\n    amount: 3\n"


func test_a_good_card_spec_gives_the_rules_text_the_game_shows() -> void:
	var shown: String = CardLook.of_definition(load(BOLT) as MmCardDefinition).rules_text
	assert_ne(shown, "", "Lightning Bolt has rules text to show.")

	var check: CardSpecCheck = CardSpecCheck.of(BOLT, FileAccess.get_file_as_string(BOLT))

	assert_false(check.has_failed)
	assert_eq(check.lines, PackedStringArray([BOLT + ": Lightning Bolt"]) + _indented(shown))


func test_an_adventurer_card_gives_its_adventures_rules_text_as_well() -> void:
	var look: CardLook = CardLook.of_definition(load(LANTERN) as MmCardDefinition)
	assert_not_null(look.adventure, "Engine ADR 0078: Ghost Lantern has an Adventure.")

	var check: CardSpecCheck = CardSpecCheck.of(LANTERN, FileAccess.get_file_as_string(LANTERN))

	assert_false(check.has_failed)
	assert_eq(check.lines[0], LANTERN + ": Ghost Lantern")
	for line: String in _indented(look.rules_text) + _indented(look.adventure.rules_text):
		assert_has(check.lines, line)
	assert_true(Array(check.lines).any(func(line: String) -> bool: return line.contains("Bind Spirit")),
		"The Adventure is named above its rules text.")


func test_a_card_spec_with_mistakes_gives_each_problem_with_its_file_and_line_and_fails() -> void:
	var problems: Array[String] = CardSpec.read(WITH_MISTAKES).problems
	assert_eq(problems.size(), 2, "The rarity and the effect.")

	var check: CardSpecCheck = CardSpecCheck.of(HAND_WRITTEN, WITH_MISTAKES)

	assert_true(check.has_failed)
	assert_eq(check.lines, PackedStringArray([HAND_WRITTEN + ": " + problems[0], HAND_WRITTEN + ": " + problems[1]]))
	assert_string_starts_with(check.lines[0], HAND_WRITTEN + ": line 4: ")
	assert_string_starts_with(check.lines[1], HAND_WRITTEN + ": line 7: ")


func test_a_file_that_is_not_a_card_spec_is_refused_unread() -> void:
	var path: String = BOLT.get_basename() + ".tres"
	var shown: String = CardLook.of_definition(load(BOLT) as MmCardDefinition).rules_text

	var check: CardSpecCheck = CardSpecCheck.of(path, FileAccess.get_file_as_string(BOLT))

	assert_true(check.has_failed)
	assert_eq(check.lines.size(), 1)
	assert_string_starts_with(check.lines[0], path + ": ")
	assert_false(check.lines[0].contains(shown), "Its text is a good Card Spec, but it is not read.")


func test_a_file_is_checked_from_its_path_and_a_missing_one_fails() -> void:
	var missing: String = "res://content/cards/alpha/no_such_card.card"
	assert_false(FileAccess.file_exists(missing))

	var found: CardSpecCheck = CardSpecCheck.of_file(BOLT)
	var not_found: CardSpecCheck = CardSpecCheck.of_file(missing)

	assert_eq(found.lines, CardSpecCheck.of(BOLT, FileAccess.get_file_as_string(BOLT)).lines)
	assert_false(found.has_failed)
	assert_true(not_found.has_failed)
	assert_eq(not_found.lines.size(), 1)
	assert_string_starts_with(not_found.lines[0], missing + ": ")


## [param text]'s lines as the check prints them, under the file they come from.
func _indented(text: String) -> PackedStringArray:
	var lines: PackedStringArray = []
	for line: String in text.split("\n"):
		lines.append(CardSpecCheck.INDENT + line)
	return lines


func test_a_potion_and_an_emblem_are_worded_as_the_hero_holds_them() -> void:
	# Engine ADR 0036: a Potion or an Emblem names itself "this potion" or "this emblem".
	var potion: CardSpecCheck = CardSpecCheck.of_file(BIG_GULP)
	var emblem: CardSpecCheck = CardSpecCheck.of_file(ELECTROMANCERS_BOON)

	assert_eq(potion.lines, PackedStringArray([BIG_GULP + ": Big Gulp",
		CardSpecCheck.INDENT + "Target creature gets +2/+2 until end of turn."]))
	assert_false(emblem.has_failed)
	assert_string_contains(emblem.lines[1], "This emblem deals 3 damage to any target.")
