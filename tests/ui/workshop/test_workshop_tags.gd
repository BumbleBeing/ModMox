extends GutTest
## WS2 (milestone 25), and the cog added at the user's asking after the port: each Mod the
## Workshop offers stands as a tag 320 by 512 pixels (signed off at 400, before the cog),
## headed by its Mod Icon in its Rarity's color, 128 pixels square, four times its size, stopped
## until its Mod is selected, over its name, its type line and its words. Every Mod in Content fits its tag, the wordiest included.


## Every Mod in Content that a Workshop sells fits a tag of 320 by 512, its cog included.
func test_every_mod_fits_its_tag_with_its_cog() -> void:
	for mod: Mod in ContentMods.all():
		if mod.is_hex or mod.rarity == Mod.Rarity.UNIQUE:
			continue
		var spot: StoreSpot = await _laid_out(mod)

		assert_eq(spot.target.size, WorkshopLayout.TAG_SIZE, "%s fits its tag" % mod.name)


## The tag is headed by its Mod Icon, stopped, in its Rarity's color, 128 pixels square and
## centered over the Mod's name.
func test_the_tag_is_headed_by_its_mod_icon() -> void:
	for rarity: Mod.Rarity in [Mod.Rarity.COMMON, Mod.Rarity.UNCOMMON, Mod.Rarity.RARE, Mod.Rarity.MYTHIC]:
		var mod: Mod = _content_mod_of(rarity)
		var spot: StoreSpot = await _laid_out(mod)

		assert_not_null(spot.icon, mod.name)
		assert_eq(spot.icon.rarity(), rarity, mod.name)
		assert_false(spot.icon.is_turning(), "stopped: %s" % mod.name)
		assert_eq(spot.icon.frame(), 0, "at rest: %s" % mod.name)
		var drawn: Rect2 = spot.icon.get_global_rect()
		assert_eq(drawn.size, Vector2(128, 128), mod.name)
		var tag: Rect2 = spot.target.get_global_rect()
		assert_almost_eq(drawn.get_center().x, tag.get_center().x, 1.0, "centered: %s" % mod.name)
		var name_label: Label = spot.target.find_children("*", "Label", true, false)[0] as Label
		assert_eq(name_label.text, mod.name)
		assert_lt(drawn.end.y, name_label.get_global_rect().position.y + 1.0, "over the name: %s" % mod.name)


## [param mod]'s tag, standing in the tree and laid out.
func _laid_out(mod: Mod) -> StoreSpot:
	var spot: StoreSpot = StoreSpot.of_mod(StoreGood.of_mod(mod), true)
	add_child_autofree(spot.root)
	await wait_process_frames(2)
	return spot


func _content_mod_of(rarity: Mod.Rarity) -> Mod:
	for mod: Mod in ContentMods.all():
		if mod.rarity == rarity and not mod.is_hex:
			return mod
	assert_true(false, "Content has a Mod of Rarity %d" % rarity)
	return null
