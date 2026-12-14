extends GutTest
## CardSpecSaver (ADR 0130): ResourceSaver writes a Card Definition to a .card file as its
## Card Spec.

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")
const BOLT_CARD: String = "user://test_card_spec_saver_bolt.card"
const BOLT_TRES: String = "user://test_card_spec_saver_bolt.tres"
const ODD_CARD: String = "user://test_card_spec_saver_odd.card"


func after_each() -> void:
	for path: String in [BOLT_CARD, BOLT_TRES, ODD_CARD]:
		DirAccess.remove_absolute(path)


func test_a_card_definition_saved_to_a_card_spec_file_is_written_as_its_card_spec() -> void:
	var path: String = BOLT_CARD

	assert_eq(ResourceSaver.save(Scenario.bolt(), path), OK)

	assert_string_starts_with(FileAccess.get_file_as_string(path), "name: Bolt\nmana_cost: {R}\n")
	assert_true(CardSpec.equal(ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE), Scenario.bolt()))


func test_a_card_definition_saved_to_a_resource_file_is_still_saved_as_one() -> void:
	var path: String = BOLT_TRES

	assert_eq(ResourceSaver.save(Scenario.bolt(), path), OK)

	assert_string_starts_with(FileAccess.get_file_as_string(path), "[gd_resource")


func test_a_card_whose_card_spec_would_not_read_back_is_not_saved() -> void:
	# An effect of no class the engine names cannot be written so that it reads back.
	var nameless: GDScript = GDScript.new()
	nameless.source_code = "extends MmEffect\n"
	nameless.reload()
	var odd: MmCardDefinition = Scenario.instant("Odd", Scenario.mana_cost(1), [], [nameless.new() as MmEffect])

	assert_ne(ResourceSaver.save(odd, ODD_CARD), OK)

	assert_push_error("Odd was not saved to %s: its Card Spec would not read back" % ODD_CARD)
	assert_false(FileAccess.file_exists(ODD_CARD))
