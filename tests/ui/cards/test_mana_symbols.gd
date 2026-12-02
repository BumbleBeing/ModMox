extends GutTest
## A mana cost is drawn one pip image to a symbol (ManaSymbols). Each symbol a card or a Mod
## Cost may hold needs its image, a hybrid symbol's drawn by tools/art/hybrid_pip.py
## (engine ADR 0077), or its pip is left blank.

## The ten hybrid symbols, each pair of colors in the order printed: {W/U} to {G/U}.
const HYBRID_PAIRS: Array[String] = ["wu", "ub", "br", "rg", "gw", "wb", "ur", "bg", "rw", "gu"]


func test_every_pip_of_every_card_and_mod_cost_in_content_has_an_image() -> void:
	var costs: Array[MmManaCost] = []
	for definition: MmCardDefinition in ContentCards.all():
		costs.append(definition.mana_cost)
	for mod: Mod in ContentMods.all():
		if mod.mod_cost != null:
			costs.append(mod.mod_cost.cost)
	for cost: MmManaCost in costs:
		for pip: String in ManaSymbols.pip_names(cost):
			assert_true(ResourceLoader.exists(ManaSymbols.FOLDER + pip + ".svg"), "%s in %s" % [pip, cost.describe()])
