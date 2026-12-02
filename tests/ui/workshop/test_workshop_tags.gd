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


## [param mod]'s tag, standing in the tree and laid out.
func _laid_out(mod: Mod) -> StoreSpot:
	var spot: StoreSpot = StoreSpot.of_mod(StoreGood.of_mod(mod), true)
	add_child_autofree(spot.root)
	await wait_process_frames(2)
	return spot
