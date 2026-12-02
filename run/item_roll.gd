class_name ItemRoll
extends RefCounted
## One Item drawn as a Trove draws each of its three (milestone 26), and as a Spoils Item is
## (milestone 24): its kind first, a Potion 40%, a Mod 45% or an Armor 15%, or by the odds it
## is given, as a Lesser or Elite Villain's Spoils are; then a Potion or a Mod drawn with the
## Tier's Rarity odds (RarityOdds), falling back to the nearest Rarity held, and an Armor
## evenly. A Mod is never a Hex, which is never held, nor a Unique one. A kind with nothing
## to draw is rolled again among the kinds that have something, so that it comes up as often,
## against each other, as the odds say (agreed at milestone 26's start).

enum Kind { POTION, MOD, ARMOR }

## Out of a hundred, how likely each kind is, in the order they are rolled.
const CHANCES: Dictionary[Kind, int] = {Kind.POTION: 40, Kind.MOD: 45, Kind.ARMOR: 15}


## An Item of [param tier] drawn from [param stream] of [param random]: one of [param potions],
## [param mods] or [param armor], its kind by [param chances]. Null when there is nothing to
## draw.
static func draw(tier: int, random: RunRandom, stream: String, potions: Array[MmCardDefinition], mods: Array[Mod],
		armor: Array[Armor], chances: Dictionary[Kind, int] = CHANCES) -> Resource:
	var pools: Dictionary[Kind, Array] = {Kind.POTION: potions, Kind.MOD: to_hand_out(mods), Kind.ARMOR: armor}
	var total: int = 0
	for kind: Kind in chances:
		if not pools[kind].is_empty():
			total += chances[kind]
	if total == 0:
		return null
	var chance: int = random.pick(stream, total)
	for kind: Kind in chances:
		if pools[kind].is_empty():
			continue
		chance -= chances[kind]
		if chance >= 0:
			continue
		if kind == Kind.ARMOR:
			return armor[random.pick(stream, armor.size())]
		return RarityOdds.draw(pools[kind], tier, random, stream)
	return null


## The Mods of [param mods] an Item may be: neither a Hex nor a Unique Mod.
static func to_hand_out(mods: Array[Mod]) -> Array[Mod]:
	var found: Array[Mod] = []
	for mod: Mod in mods:
		if not mod.is_hex and mod.rarity != Mod.Rarity.UNIQUE:
			found.append(mod)
	return found
