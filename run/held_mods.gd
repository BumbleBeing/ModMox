class_name HeldMods
extends RefCounted
## The Mods the Hero holds and has not applied. The same Mod held twice is one kind with a
## count of two.

## Where each Mod applied is logged (milestone 21), or null for none.
var run_log: RunLog = null

var _mods: Array[Mod] = []


func add(mod: Mod) -> void:
	_mods.append(mod)


## The Mods held as plain data, for a saved run (ADR 0074): their paths, each as often as
## it is held, in the order held.
func to_data() -> Dictionary:
	return {"mods": SavedRun.paths_of(_mods)}


## The Mods [param data] holds, as to_data() made it.
static func from_data(data: Dictionary) -> HeldMods:
	var held: HeldMods = HeldMods.new()
	for path: Variant in data["mods"]:
		held._mods.append(SavedRun.content_at(str(path)) as Mod)
	return held


## Each kind of Mod held, once, in the order first held.
func kinds() -> Array[Mod]:
	var result: Array[Mod] = []
	for mod: Mod in _mods:
		if not result.has(mod):
			result.append(mod)
	return result


func count_of(mod: Mod) -> int:
	return _mods.count(mod)


## Gives up one held [param mod], as when it is sold. False if none is held.
func remove(mod: Mod) -> bool:
	if not _mods.has(mod):
		return false
	_mods.remove_at(_mods.rfind(mod))
	return true


## The cards [param mod] could go on (ADR 0029): every card of [param collection] it is
## applicable to, in the Collection's order, and after them one free basic land of each of
## [param basic_lands] it is applicable to, in their order. A free basic land here stands for
## a fresh copy, which the Collection takes in when the Mod is applied to it; until then it
## has an identity below zero, to be told apart by.
func candidates(mod: Mod, collection: Collection, basic_lands: Array[MmCardDefinition]) -> Array[DeckbuilderCard]:
	var found: Array[DeckbuilderCard] = []
	for owned: DeckbuilderCard in collection.cards():
		if mod.is_applicable_to(owned):
			found.append(owned)
	for index: int in basic_lands.size():
		var run_card: MmRunCard = MmRunCard.new()
		run_card.base = basic_lands[index]
		var land: DeckbuilderCard = DeckbuilderCard.new(-1 - index, run_card)
		if mod.is_applicable_to(land):
			found.append(land)
	return found


## Whether any card could take [param mod], as candidates() has it.
func has_candidates(mod: Mod, collection: Collection, basic_lands: Array[MmCardDefinition]) -> bool:
	return not candidates(mod, collection, basic_lands).is_empty()


## Applies one held [param mod] to [param card] and uses it up. This is final: it changes
## the card in [param collection], not the Working Deck. A free basic land becomes the
## Collection's with its first Mod (A558). False if the Mod is not held or not applicable.
func apply(mod: Mod, card: DeckbuilderCard, collection: Collection) -> bool:
	if not _mods.has(mod) or not mod.is_applicable_to(card):
		return false
	_mods.erase(mod)
	card.attach(mod)
	collection.adopt(card)
	if run_log != null:
		run_log.record("mod_applied", {
			"mod": mod.resource_path, "card": card.id, "base": card.run_card.base.resource_path,
		})
	return true
