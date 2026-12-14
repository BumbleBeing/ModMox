extends GutTest
## CardSpecLoader (ADR 0130): load() reaches a .card file as it reaches a .tres.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const WHITE := MmCardTypes.CardColor.WHITE
## What every file the tests here save begins with: each is removed after each test.
const SAVED: String = "test_card_spec_loader_"


func after_each() -> void:
	for file_name: String in DirAccess.get_files_at("user://"):
		if file_name.begins_with(SAVED):
			DirAccess.remove_absolute("user://" + file_name)


func test_a_card_spec_file_loads_as_its_card_definition_with_its_path() -> void:
	var path: String = _file("bolt", CardSpec.write(Scenario.bolt()))

	var loaded: MmCardDefinition = load(path) as MmCardDefinition

	assert_not_null(loaded)
	assert_eq(loaded.resource_path, path)
	assert_true(CardSpec.equal(loaded, Scenario.bolt()))
	assert_same(load(path), loaded, "Loaded once and shared, as a .tres is (ADR 0004).")


func test_a_card_spec_file_that_cannot_be_read_loads_as_nothing_and_says_where() -> void:
	var path: String = _file("typo", "name: Bolt\nmana_cost: {Q}\nrarity: common\n")

	var loaded: Resource = load(path)

	assert_null(loaded)
	assert_push_error("test_card_spec_loader_typo.card: line 2: {Q} is not a mana symbol")
	assert_engine_error("Failed loading resource")


func test_a_card_keeps_its_own_problems_when_reading_it_loads_a_linked_card_spec() -> void:
	var soldier: String = _file("soldier", CardSpec.write(Scenario.token(1, 1, [WHITE], ["Soldier"])))

	var spec: CardSpec = CardSpec.read(_call_making(soldier, "{Q}"))

	assert_eq(spec.problems, ["line 2: {Q} is not a mana symbol (use {2}, {X}, {W}, {U}, {B}, {R}, {G}, {C} or {W/U})"]
		as Array[String])


func test_a_card_whose_linked_card_spec_cannot_be_read_cannot_be_read_either() -> void:
	var soldier: String = _file("broken_soldier", "name: Soldier Token\ntypes: Creatur\nrarity: common\n")

	var spec: CardSpec = CardSpec.read(_call_making(soldier, "{W}"))

	assert_eq(spec.problems, ["line 7: %s could not be read" % soldier] as Array[String])
	assert_push_error("test_card_spec_loader_broken_soldier.card: line 2:")
	assert_engine_error("Failed loading resource")


func test_a_card_spec_file_has_no_uid() -> void:
	# ADR 0130: Content names a card by its path; a hand-written file carries nothing hidden.
	var path: String = _file("no_uid", CardSpec.write(Scenario.bolt()))

	assert_eq(ResourceLoader.get_resource_uid(path), ResourceUID.INVALID_ID)


func test_a_resource_file_that_links_a_card_spec_file_loads_it_as_the_shared_card() -> void:
	var path: String = _file("based", CardSpec.write(Scenario.bolt()))
	var run_card: MmRunCard = MmRunCard.new()
	run_card.base = load(path)
	var run_card_path: String = "user://%srun_card.tres" % SAVED
	assert_eq(ResourceSaver.save(run_card, run_card_path), OK)

	var reloaded: MmRunCard = ResourceLoader.load(run_card_path, "", ResourceLoader.CACHE_MODE_IGNORE) as MmRunCard

	assert_string_contains(FileAccess.get_file_as_string(run_card_path), "path=\"%s\"" % path)
	assert_same(reloaded.base, load(path))


## [param text] saved as the .card file named for this test file and [param file_name].
func _file(file_name: String, text: String) -> String:
	var path: String = "user://%s%s.card" % [SAVED, file_name]
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	return path


## An instant costing [param cost] that makes the token at [param token_path], its link on line 7.
func _call_making(token_path: String, cost: String) -> String:
	return "\n".join(["name: Call", "mana_cost: " + cost, "types: Instant", "rarity: common", "ability: Spell", "  effect: CreateToken",
		"    token: " + token_path, ""])
