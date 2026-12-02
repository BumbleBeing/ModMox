extends GutTest
## Milestone 24: what each page of the Satchel lists (game glossary), worked out apart from the
## window. One entry for each kind of Item held, with its count; Armor sorted by Armor Slot and
## then by name, Mods and Potions rarest first and then by name; each with its type line and
## its words, which are never written by hand.

const ArmorSample := preload("res://tests/support/armor_sample.gd")
const BIG_GULP: String = "res://content/potions/big_gulp.tres"
const Page := SatchelEntries.Page

var _run: Run


func before_each() -> void:
	_run = Run.debug(7)
	_run.held_armor = HeldArmor.new()
	_run.held_mods = HeldMods.new()
	_run.held_potions = HeldPotions.new()


## S4: one entry for each kind held, with how many, and the count after its name only when
## more than one is held.
func test_each_kind_held_is_one_entry_with_its_count() -> void:
	var helm: Armor = ArmorSample.armor("Lionsguard Helm", Armor.Slot.HELM, [ArmorSample.life(3)])
	_run.held_armor.add(helm)
	_run.held_armor.add(helm)
	var big_gulp: MmCardDefinition = load(BIG_GULP) as MmCardDefinition
	_run.held_potions.add(big_gulp)

	var armor: Array[SatchelEntry] = SatchelEntries.of(_run, Page.ARMOR)
	var potions: Array[SatchelEntry] = SatchelEntries.of(_run, Page.POTIONS)

	assert_eq(armor.size(), 1)
	assert_eq(armor[0].count, 2)
	assert_eq(armor[0].title(), "Lionsguard Helm ×2")
	assert_eq(potions.size(), 1)
	assert_eq(potions[0].title(), "Big Gulp")


## S6: an Armor's type line names its Armor Slot, and its words are its Starting Conditions'.
func test_an_armors_type_line_is_its_slot_and_its_words_its_starting_conditions() -> void:
	_run.held_armor.add(ArmorSample.armor("Lionsguard Helm", Armor.Slot.HELM,
		[ArmorSample.life(3), ArmorSample.mulligans(1)]))

	var entry: SatchelEntry = SatchelEntries.of(_run, Page.ARMOR)[0]

	assert_eq(entry.type_line, "Helm")
	assert_eq(entry.lines, ["You start each encounter with 3 more life.",
		"You start each encounter with an extra free mulligan."] as Array[String])


## S6: a Mod's type line names its Rarity and the card types it accepts, and its words are
## ModText's.
func test_a_mods_type_line_and_words_are_mod_texts() -> void:
	var violent: Mod = load("res://content/mods/violent.tres") as Mod
	_run.held_mods.add(violent)

	var entry: SatchelEntry = SatchelEntries.of(_run, Page.MODS)[0]

	assert_eq(entry.type_line, ModText.type_line_of(violent))
	assert_eq(entry.type_line, "Mythic Creature Mod")
	assert_eq(entry.lines, [ModText.of(violent)] as Array[String])


## S6: a Potion's type line is its Rarity and "Potion", and its words are its rules text.
func test_a_potions_type_line_is_its_rarity_and_potion() -> void:
	var big_gulp: MmCardDefinition = load(BIG_GULP) as MmCardDefinition
	_run.held_potions.add(big_gulp)

	var entry: SatchelEntry = SatchelEntries.of(_run, Page.POTIONS)[0]

	assert_eq(entry.type_line, "Common Potion")
	assert_eq(entry.lines, AbilityText.lines_of(big_gulp.abilities, AbilityText.POTION_NOUN))
	assert_false(entry.lines.is_empty())
	assert_false(entry.lines[0].contains("["), entry.lines[0])


## S9: an entry says whether its Armor is Worn, and only an Armor's takes a click.
func test_an_entry_knows_whether_it_is_worn_and_whether_it_takes_a_click() -> void:
	var helm: Armor = ArmorSample.armor("Lionsguard Helm", Armor.Slot.HELM, [ArmorSample.life(3)])
	var other: Armor = ArmorSample.armor("Gravewatch Helm", Armor.Slot.HELM, [ArmorSample.life(1)])
	_run.held_armor.add(helm)
	_run.held_armor.add(other)
	_run.held_armor.put_on(helm)
	_run.held_mods.add(load("res://content/mods/violent.tres") as Mod)
	_run.held_potions.add(load(BIG_GULP) as MmCardDefinition)

	var armor: Array[SatchelEntry] = SatchelEntries.of(_run, Page.ARMOR)

	assert_eq(_titles(armor), ["Gravewatch Helm", "Lionsguard Helm"] as Array[String])
	assert_false(armor[0].is_worn)
	assert_true(armor[1].is_worn)
	assert_true(armor[0].takes_clicks())
	assert_false(SatchelEntries.of(_run, Page.MODS)[0].takes_clicks())
	assert_false(SatchelEntries.of(_run, Page.POTIONS)[0].takes_clicks())


func _titles(entries: Array[SatchelEntry]) -> Array[String]:
	var found: Array[String] = []
	for entry: SatchelEntry in entries:
		found.append(entry.title())
	return found
