extends GutTest
## CP10, for each Pack (Choose your Packs, game ADR 0124): every Pack authored in
## content/packs/ is well made, and no two share a name. That every color is held by at least
## three Packs is checked once Choose your Packs offers them.


func test_every_pack_in_content_is_well_made() -> void:
	for pack: Pack in ContentPacks.all():
		assert_eq(pack.problems(), [] as Array[String], pack.resource_path)


func test_no_two_packs_share_a_name() -> void:
	var names: Array[String] = []
	for pack: Pack in ContentPacks.all():
		assert_false(names.has(pack.name.to_lower()), pack.name)
		names.append(pack.name.to_lower())


func test_content_lists_its_packs_by_name() -> void:
	var names: Array[String] = []
	for pack: Pack in ContentPacks.all():
		names.append(pack.name)
	var sorted: Array[String] = names.duplicate()
	sorted.sort_custom(func(first: String, second: String) -> bool: return first.naturalnocasecmp_to(second) < 0)

	assert_eq(names, sorted)
