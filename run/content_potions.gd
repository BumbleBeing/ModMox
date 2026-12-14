class_name ContentPotions
extends RefCounted
## The Potions authored in Content, one Card Spec file (.card) each in content/potions/
## (engine ADR 0036, ADR 0130), added with /add-potion, which a Store stocks from
## (milestone 24).

const FOLDER: String = "res://content/potions/"


## Every Potion in Content, by file name.
static func all() -> Array[MmCardDefinition]:
	var found: Array[MmCardDefinition] = []
	if not DirAccess.dir_exists_absolute(FOLDER):
		return found
	var files: PackedStringArray = DirAccess.get_files_at(FOLDER)
	files.sort()
	for file: String in files:
		# A .card file is exported as it is, never remapped as a .tres is.
		if file.get_extension() == CardSpecLoader.EXTENSION:
			found.append(load(FOLDER + file) as MmCardDefinition)
	return found


## The Potion in Content whose file is named [param file_name], without its extension, or null.
static func named(file_name: String) -> MmCardDefinition:
	var path: String = FOLDER + file_name + "." + CardSpecLoader.EXTENSION
	if not ResourceLoader.exists(path):
		return null
	return load(path) as MmCardDefinition


## What keeps [param potion] from being a Potion (game glossary, engine ADR 0036), or none: a
## name, a Rarity from Common to Mythic, no mana cost and no card types, and one activated
## ability whose cost uses it up. The engine checks none of it, since a Potion reaches it as a
## plain Card Definition on its own list.
static func problems_of(potion: MmCardDefinition) -> Array[String]:
	var found: Array[String] = []
	if potion.name == "":
		found.append("A Potion needs a name.")
	if not potion.card_types.is_empty():
		found.append("A Potion has no card types.")
	if potion.mana_cost != null:
		found.append("A Potion has no mana cost.")
	if potion.rarity == MmCardDefinition.Rarity.POWER_NINE:
		found.append("A Potion is Common, Uncommon, Rare or Mythic.")
	if potion.abilities.size() != 1:
		found.append("A Potion has one ability.")
		return found
	var ability: ActivatedAbility = potion.abilities[0] as ActivatedAbility
	if ability == null:
		found.append("A Potion's ability is an activated ability.")
		return found
	if not ability.costs.any(func(cost: MmCost) -> bool: return cost is UseUpCost):
		found.append("A Potion's ability uses it up as a cost.")
	if ability.is_once_each_game or ability.is_once_each_turn:
		found.append("A Potion is gone once used, so its ability is never once each game or turn.")
	return found
