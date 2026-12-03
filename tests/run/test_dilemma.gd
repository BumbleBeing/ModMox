extends GutTest
## DR11 (milestone 27): Dilemma.problems() refuses a Dilemma with no Choice or more than three,
## no title or words, a picture that names neither a card nor a Portrait, or a Unique Mod in a
## Common Dilemma. And the gold a Dilemma's words name through a stand-in grows with the Tier
## as the Spoils' gold does.

const Sample := preload("res://tests/support/dilemma_sample.gd")


func test_a_whole_dilemma_has_no_problems() -> void:
	assert_eq(_one_choice().problems(), [] as Array[String])


func test_a_dilemma_needs_a_choice() -> void:
	var dilemma: Dilemma = Sample.dilemma("Empty", [])

	assert_false(dilemma.problems().is_empty())


func test_a_dilemma_has_no_more_than_three_choices() -> void:
	var dilemma: Dilemma = Sample.dilemma("Crowded", [
		Sample.choice("One"), Sample.choice("Two"), Sample.choice("Three"), Sample.choice("Four")])

	assert_false(dilemma.problems().is_empty())
	dilemma.choices.pop_back()
	assert_eq(dilemma.problems(), [] as Array[String], "three are allowed")


func test_a_dilemma_needs_a_title_and_words() -> void:
	var untitled: Dilemma = _one_choice()
	untitled.title = ""
	var wordless: Dilemma = _one_choice()
	wordless.words = "  "

	assert_false(untitled.problems().is_empty(), "no title")
	assert_false(wordless.problems().is_empty(), "no words")


func test_a_dilemma_needs_a_picture_naming_a_card_or_a_portrait() -> void:
	var bare: Dilemma = _one_choice()
	bare.art = ""
	var portrait: Dilemma = _one_choice()
	portrait.art = ""
	portrait.portrait = Villain.new()

	assert_false(bare.problems().is_empty(), "no picture")
	assert_eq(portrait.problems(), [] as Array[String], "a Portrait is a picture")


func test_a_unique_mod_is_refused_in_a_common_dilemma() -> void:
	var mirroring: Mod = load(Sample.MIRRORING) as Mod
	var dilemma: Dilemma = Sample.dilemma("Mirror", [Sample.choice("Take it", [Sample.item_gained(mirroring)])])

	assert_eq(mirroring.rarity, Mod.Rarity.UNIQUE)
	assert_false(dilemma.problems().is_empty(), "Common")
	dilemma.is_rare = true
	assert_eq(dilemma.problems(), [] as Array[String], "Rare")


func test_a_choice_left_to_chance_has_odds_adding_up_to_100() -> void:
	var dilemma: Dilemma = Sample.dilemma("Wager", [
		Sample.chance("Bet", [Sample.fall(60, [Sample.gold(40)]), Sample.fall(30, [Sample.gold(-40)])])])

	assert_false(dilemma.problems().is_empty())
	dilemma.choices[0].falls[1].odds = 40
	assert_eq(dilemma.problems(), [] as Array[String])


func test_a_stand_in_needs_its_amount() -> void:
	var dilemma: Dilemma = _one_choice()
	dilemma.words = "{stake} gold says you can't beat me."

	assert_false(dilemma.problems().is_empty())
	dilemma.stand_ins["stake"] = 40
	assert_eq(dilemma.problems(), [] as Array[String])


## CN4: an amount in a Dilemma's words reads its Tier 1 amount grown with the Tier as the
## Spoils' gold is.
func test_a_stand_in_is_filled_with_its_amount_grown_with_the_tier() -> void:
	var dilemma: Dilemma = _one_choice()
	dilemma.stand_ins["stake"] = 40

	assert_eq(dilemma.fill("{stake} gold says you can't beat me.", 1), "40 gold says you can't beat me.")
	assert_eq(dilemma.fill("{stake} gold", 3), "%d gold" % SpoilsRoll.grown_gold(40, 3))
	assert_eq(SpoilsRoll.grown_gold(40, 3), 80, "each Tier past the first adds half")


func test_a_hex_goes_on_a_picked_card_and_a_mod_only_on_a_random_one() -> void:
	var sharp: Mod = load(Sample.SHARP) as Mod
	var mundane: Mod = load(Sample.MUNDANE) as Mod
	var picked_mod: Dilemma = Sample.dilemma("Sharp", [Sample.choice("Take it", [Sample.mod_on_card(sharp, true)])])
	var picked_hex: Dilemma = Sample.dilemma("Hex", [Sample.choice("Take it", [Sample.mod_on_card(mundane, true)])])

	assert_false(picked_mod.problems().is_empty())
	assert_eq(picked_hex.problems(), [] as Array[String])


func _one_choice() -> Dilemma:
	return Sample.dilemma("A Quiet Grove", [Sample.choice("Rest", [Sample.hearts(1)])])
