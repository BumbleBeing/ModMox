extends GutTest
## Every Armor in Content is well shaped (game ADR 0106) and still reads as it did when it was
## added with /add-armor. ACCEPTED holds those words, so a later change to
## StartingConditionText or AbilityText shows here as a change to what an Armor says.

const CONTENT_ROOT: String = "res://content/armor/"
const EMBLEMS: String = "res://content/emblems/"
const ICONS: String = "res://ui/sprites/armor/"
## Each Armor's file name and the words StartingConditionText wrote for it when it was
## accepted, a sentence for each Starting Condition, one to a line.
const ACCEPTED: Dictionary[String, String] = {
	"bramblewrought_greaves": "You get an emblem with \"{G}: Create a Monster Role token attached to target creature you control. Activate only as a sorcery and only once each game.\"",
	"bramblewrought_cuirass":"You get an emblem with \"Whenever a nontoken creature you control enters, target creature you control gets +1/+1 and gains trample until end of turn.\"",
	"bramblewrought_helm":"You get an emblem with \"{1}{G}: Search your library for a basic land card, reveal it, put it into your hand, then shuffle. Activate only as a sorcery and only once each game.\"",
	"cindercast_greaves":"You get an emblem with \"{R}: Create a Wicked Role token attached to target creature you control. Activate only as a sorcery and only once each game.\"",
	"cindercast_cuirass":"You get an emblem with \"If a source you control would deal noncombat damage to a permanent or player, it deals that much damage plus 1 instead.\"",
	"cindercast_helm":"You get an emblem with \"{R}, Discard a card: Draw a card. Activate only as a sorcery and only once each game.\"",
	"gravewatch_greaves":"You get an emblem with \"{1}{B}: Create a Cursed Role token attached to target creature. Activate only as a sorcery and only once each game.\"",
	"gravewatch_cuirass":"You get an emblem with \"Whenever one or more creatures you control die, each opponent loses 1 life. You gain 1 life. This ability triggers only once each turn.\"",
	"gravewatch_helm":"You get an emblem with \"{1}{B}: Return target creature card from your graveyard to your hand. Activate only as a sorcery and only once each game.\"",
	"lionsguard_cuirass": "You get an emblem with \"{0}: Until end of turn, each creature you control enters with an additional +1/+1 counter on it. Activate only as a sorcery and only once each game.\"",
	"lionsguard_greaves": "You get an emblem with \"{W}: Create a Royal Role token attached to target creature you control. Activate only as a sorcery and only once each game.\"",
	"lionsguard_helm":"You get an emblem with \"{1}{W}: Look at the top five cards of your library. You may reveal a creature card from among them and put it into your hand. Put the rest on the bottom of your library in a random order. Activate only as a sorcery and only once each game.\"",
	"seers_cuirass": "You get an emblem with \"Whenever a creature you control deals combat damage to a player, scry 1.\"",
	"seers_greaves": "You get an emblem with \"{U}: Create a Sorcerer Role token attached to target creature you control. Activate only as a sorcery and only once each game.\"",
	"seers_helm": "You get an emblem with \"{1}{U}: Draw a card. Activate only as a sorcery and only once each game.\"",
}


## A11: every Armor in Content passes the shape check.
func test_every_armor_in_content_is_well_shaped() -> void:
	if _armor_files().is_empty():
		pass_test("No Armor is authored yet.")
	for file_name: String in _armor_files():
		var armor: Armor = _load(file_name)
		assert_not_null(armor, "%s is an Armor." % file_name)
		if armor != null:
			assert_eq(armor.problems(), [] as Array[String], file_name)


## A11: every Armor is named for its file, apostrophes dropped, and no two share a name.
func test_every_armor_is_named_for_its_file_and_no_two_share_a_name() -> void:
	if _armor_files().is_empty():
		pass_test("No Armor is authored yet.")
	var seen: Dictionary[String, String] = {}
	for file_name: String in _armor_files():
		var armor: Armor = _load(file_name)
		if armor == null:
			continue
		assert_eq(file_name, armor.name.to_snake_case().replace("'", ""), "An Armor's file is named for it.")
		assert_false(seen.has(armor.name), "%s and %s are both named %s." % [file_name, seen.get(armor.name, ""), armor.name])
		seen[armor.name] = file_name


## A11: an Armor's icon is the one named for it in the Armor sprites, and its Emblem, if it
## has one, is the one named for it in the Emblems, with its name.
func test_every_armors_icon_and_emblem_are_named_for_it() -> void:
	if _armor_files().is_empty():
		pass_test("No Armor is authored yet.")
	for file_name: String in _armor_files():
		var armor: Armor = _load(file_name)
		if armor == null:
			continue
		if armor.icon != null:
			assert_eq(armor.icon.resource_path, ICONS + file_name + ".png", file_name)
		var emblems: Array[MmCardDefinition] = []
		for condition: StartingCondition in armor.starting_conditions:
			if condition is EmblemStartingCondition and (condition as EmblemStartingCondition).emblem != null:
				emblems.append((condition as EmblemStartingCondition).emblem)
		assert_lt(emblems.size(), 2, "%s brings one Emblem at most, holding every ability it gives." % file_name)
		for emblem: MmCardDefinition in emblems:
			assert_eq(emblem.resource_path, EMBLEMS + file_name + ".tres", file_name)
			assert_eq(emblem.name, armor.name, "%s's Emblem has its name." % file_name)


## A11: every Armor reads as it did when it was accepted.
func test_every_armor_reads_as_it_was_accepted() -> void:
	var files: Array[String] = _armor_files()
	if files.is_empty() and ACCEPTED.is_empty():
		pass_test("No Armor is authored yet.")
	for file_name: String in files:
		assert_true(ACCEPTED.has(file_name), "%s has no accepted words." % file_name)
		var armor: Armor = _load(file_name)
		if armor != null and ACCEPTED.has(file_name):
			assert_eq("\n".join(StartingConditionText.lines_of(armor.starting_conditions)), ACCEPTED[file_name], file_name)
	for file_name: String in ACCEPTED:
		assert_true(files.has(file_name), "Accepted words for %s, which has no file." % file_name)


func _load(file_name: String) -> Armor:
	return load(CONTENT_ROOT + file_name + ".tres") as Armor


## The file name of every Armor under CONTENT_ROOT, in order.
func _armor_files() -> Array[String]:
	var found: Array[String] = []
	if not DirAccess.dir_exists_absolute(CONTENT_ROOT):
		return found
	for file: String in DirAccess.get_files_at(CONTENT_ROOT):
		# An exported game lists a resource as "name.tres.remap".
		var armor: String = file.trim_suffix(".remap")
		if armor.ends_with(".tres"):
			found.append(armor.get_basename())
	found.sort()
	return found
