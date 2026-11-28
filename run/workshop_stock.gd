class_name WorkshopStock
extends RefCounted
## What a Workshop has for sale (milestone 25, ADR 0071): four Mods, rolled as the Hero arrives
## from a stream of its own of the Run Seed (ADR 0025) and never restocked, and whether the
## visit's one Duplication has been used. While the Hero stands on the Workshop's Node it is run
## state, what has been bought there included, so a saved run comes back to the Workshop
## exactly as it was left.
##
## Each Mod is drawn on its own with the Tier's Rarity odds (RarityOdds), falling back to the
## nearest Rarity held, from every authored Mod that is not a Hex, and never a Unique one. One
## Workshop may offer the same Mod twice, as a Store's Potions may come up twice (agreed at the
## milestone's start). With no Mod to draw, it offers nothing.

const MODS: int = 4

## Whether the visit's one Duplication has been used.
var is_duplication_used: bool = false

var _goods: Array[StoreGood] = []


## The stock a Workshop of [param tier] rolls from Content: every Mod, drawn from
## [param random].
static func of_content(tier: int, random: RunRandom) -> WorkshopStock:
	return roll(tier, random, ContentMods.all())


## The stock of a Workshop of [param tier] drawn from [param random], its Mods from those of
## [param mods] for sale: no Hex and no Unique Mod.
static func roll(tier: int, random: RunRandom, mods: Array[Mod]) -> WorkshopStock:
	var stock: WorkshopStock = WorkshopStock.new()
	var for_sale: Array[Mod] = mods.filter(func(mod: Mod) -> bool:
		return not mod.is_hex and mod.rarity != Mod.Rarity.UNIQUE)
	if for_sale.is_empty():
		return stock
	for index: int in MODS:
		stock._goods.append(StoreGood.of_mod(RarityOdds.draw(for_sale, tier, random, RunRandom.WORKSHOP_STOCK) as Mod))
	return stock


## Every Mod, in the order rolled, Sold ones included.
func goods() -> Array[StoreGood]:
	return _goods.duplicate()


func has(good: StoreGood) -> bool:
	return _goods.has(good)


## The stock as plain data, for a saved run (ADR 0074): each Mod in the order rolled, and
## whether the Duplication has been used.
func to_data() -> Dictionary:
	var saved: Array = []
	for good: StoreGood in _goods:
		saved.append(good.to_data())
	return {"goods": saved, "is_duplication_used": is_duplication_used}


## The stock [param data] holds, as to_data() made it.
static func from_data(data: Dictionary) -> WorkshopStock:
	var stock: WorkshopStock = WorkshopStock.new()
	for good: Dictionary in data["goods"]:
		stock._goods.append(StoreGood.from_data(good))
	stock.is_duplication_used = bool(data["is_duplication_used"])
	return stock
