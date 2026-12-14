class_name TroveOffer
extends RefCounted
## What a Trove offers (milestone 26, game glossary): three Items, of which the Hero takes one.
## They are rolled as the Hero arrives, from a stream of the Trove's own of the Run Seed (ADR
## 0025), each as ItemRoll draws one, and one Trove never offers the same Item twice. Until one
## is taken the offer is run state, so a saved run comes back to the same three; once one is
## taken the other two are gone.

const ITEMS: int = 3

var _items: Array[Resource] = []


## The offer of a Trove of [param tier] from Content: every Potion, Mod and Armor, drawn from
## [param random].
static func of_content(tier: int, random: RunRandom) -> TroveOffer:
	return roll(tier, random, ContentPotions.all(), ContentMods.all(), ContentArmor.all())


## The offer of a Trove of [param tier] drawn from [param random], from [param potions],
## [param mods] and [param armor]. Each Item is drawn from those not yet offered; with fewer
## than three to draw, it offers what there is.
static func roll(tier: int, random: RunRandom, potions: Array[MmCardDefinition], mods: Array[Mod],
		armor: Array[Armor]) -> TroveOffer:
	var offer: TroveOffer = TroveOffer.new()
	for index: int in ITEMS:
		var potions_left: Array[MmCardDefinition] = []
		potions_left.assign(potions.filter(offer._is_not_offered))
		var mods_left: Array[Mod] = []
		mods_left.assign(mods.filter(offer._is_not_offered))
		var armor_left: Array[Armor] = []
		armor_left.assign(armor.filter(offer._is_not_offered))
		var drawn: Resource = ItemRoll.draw(tier, random, RunRandom.TROVE, potions_left, mods_left, armor_left)
		if drawn == null:
			break
		offer._items.append(drawn)
	return offer


## An offer of [param items], in that order, as a saved run's is.
static func holding(items: Array[Resource]) -> TroveOffer:
	var offer: TroveOffer = TroveOffer.new()
	offer._items = items.duplicate()
	return offer


## The Items offered, in the order rolled.
func items() -> Array[Resource]:
	return _items.duplicate()


## The offer as plain data, for a saved run (ADR 0074): each Item's path, in order.
func to_data() -> Dictionary:
	return {"items": SavedRun.paths_of(_items)}


## The offer [param data] holds, as to_data() made it.
static func from_data(data: Dictionary) -> TroveOffer:
	var items: Array[Resource] = []
	for path: Variant in data["items"]:
		items.append(SavedRun.content_at(str(path)))
	return holding(items)


func _is_not_offered(item: Resource) -> bool:
	return not _items.has(item)
