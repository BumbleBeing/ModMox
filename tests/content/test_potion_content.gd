extends GutTest
## Every Potion in Content is well shaped (engine ADR 0036) and still reads as it did when it
## was added with /add-potion. ACCEPTED holds those words, so a later change to AbilityText
## shows here as a change to what a Potion says. What each one does in play is tested in
## test_emblem_and_potion_content.gd.

const CONTENT_ROOT: String = "res://content/potions/"
## Each Potion's file name and the words AbilityText wrote for it when it was accepted, one
## line for its one ability.
const ACCEPTED: Dictionary[String, String] = {
	"big_gulp": "Target creature gets +2/+2 until end of turn.",
	"cardinale": "Target creature gains flying until end of turn.",
	"demonic_brewtor": "Search your library for a card, put it into your hand, then shuffle. Activate only as a sorcery.",
	"diviners_delight": "Draw a card.",
	"fireball_fizz": "This potion deals 3 damage to any target.",
	"fogbrew": "Prevent all damage that would be dealt to and dealt by target creature this turn.",
	"forceful_swill": "Counter target spell.",
	"mind_hazy": "Each opponent discards a card. Activate only as a sorcery.",
	"twinning_tonic": "Create a token that's a copy of target creature. Activate only as a sorcery.",
}


func test_every_potion_in_content_is_well_shaped() -> void:
	assert_true(_potion_files().has("big_gulp"), "The scan found the Potions.")
	for file_name: String in _potion_files():
		var potion: MmCardDefinition = _load(file_name)
		assert_not_null(potion, "%s is a Card Definition." % file_name)
		if potion != null:
			assert_eq(ContentPotions.problems_of(potion), [] as Array[String], file_name)


## A Potion's file name is its key: PotionArt finds its icon by it, and a saved run holds it.
func test_every_potion_is_named_for_its_file_and_no_two_share_a_name() -> void:
	var files: Array[String] = _potion_files()
	assert_gt(files.size(), 0, "The scan found the Potions.")
	var seen: Dictionary[String, String] = {}
	for file_name: String in files:
		var potion: MmCardDefinition = _load(file_name)
		if potion == null:
			continue
		assert_eq(file_name, potion.name.to_snake_case().replace("'", ""), "A Potion's file is named for it, apostrophes dropped.")
		assert_false(seen.has(potion.name), "%s and %s are both named %s." % [file_name, seen.get(potion.name, ""), potion.name])
		seen[potion.name] = file_name


func test_every_potion_reads_as_it_was_accepted() -> void:
	var files: Array[String] = _potion_files()
	assert_gt(files.size(), 0, "The scan found the Potions.")
	for file_name: String in files:
		assert_true(ACCEPTED.has(file_name), "%s has no accepted words." % file_name)
		var potion: MmCardDefinition = _load(file_name)
		if potion != null and ACCEPTED.has(file_name):
			assert_eq("\n".join(AbilityText.lines_of(potion.abilities, AbilityText.POTION_NOUN)), ACCEPTED[file_name], file_name)
	for file_name: String in ACCEPTED:
		assert_true(files.has(file_name), "Accepted words for %s, which has no file." % file_name)


func _load(file_name: String) -> MmCardDefinition:
	return load(CONTENT_ROOT + file_name + ".card") as MmCardDefinition


## The file name of every Potion under CONTENT_ROOT, in order.
func _potion_files() -> Array[String]:
	var found: Array[String] = []
	if not DirAccess.dir_exists_absolute(CONTENT_ROOT):
		return found
	for file: String in DirAccess.get_files_at(CONTENT_ROOT):
		# A Card Spec file is exported as it is, never remapped as a .tres is (engine ADR 0130).
		if file.ends_with(".card"):
			found.append(file.get_basename())
	found.sort()
	return found
