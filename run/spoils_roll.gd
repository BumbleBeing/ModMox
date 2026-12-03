class_name SpoilsRoll
extends RefCounted
## Rolls the Spoils of a win (milestone 18, ADR 0039) from the Villain's Rank where it was
## met, the Stage's Tier and the Villain's deck for that Tier, each part from a stream of
## its own of the Run Seed (ADR 0025). The numbers are placeholders, retuned against the
## Store's prices in milestone 24, which added the Item: paid now and then by its Rank, and
## drawn as a Trove's are (ItemRoll), by its Rank's odds of each kind.

## The gold each Rank pays at Tier 1, from the first number to the second.
const GOLD: Dictionary[StageMap.Kind, Vector2i] = {
	StageMap.Kind.LESSER: Vector2i(15, 30),
	StageMap.Kind.ELITE: Vector2i(35, 55),
	StageMap.Kind.BOSS: Vector2i(85, 130),
}
## Each Tier past the first adds this share of Tier 1's gold to both ends of the range.
const GOLD_PER_TIER: float = 0.5
## Out of a hundred, how often each Rank pays an Item.
const ITEM_CHANCE: Dictionary[StageMap.Kind, int] = {
	StageMap.Kind.LESSER: 15,
	StageMap.Kind.ELITE: 35,
	StageMap.Kind.BOSS: 100,
}
## Out of a hundred, how likely an Item from a Lesser or an Elite Villain is to be each kind.
## A Boss's are a Trove's (ItemRoll.CHANCES).
const LESSER_ITEM_KINDS: Dictionary[ItemRoll.Kind, int] = {
	ItemRoll.Kind.POTION: 60, ItemRoll.Kind.MOD: 35, ItemRoll.Kind.ARMOR: 5,
}
## How often each Rank pays 1, 2 or 3 cards, in tenths.
const CARD_ODDS: Dictionary[StageMap.Kind, Array] = {
	StageMap.Kind.LESSER: [6, 3, 1],
	StageMap.Kind.ELITE: [4, 4, 2],
	StageMap.Kind.BOSS: [0, 5, 5],
}

## The Items in Content a Spoils Item is drawn from, loaded once: Content does not change
## while the game runs.
static var _potions: Array[MmCardDefinition] = []
static var _mods: Array[Mod] = []
static var _armor: Array[Armor] = []
static var _is_loaded: bool = false


## [param amount] of gold at Tier 1, grown to [param tier] as the Spoils' gold grows: each
## Tier past the first adds GOLD_PER_TIER of it. A Dilemma's gold grows so too (milestone 27).
static func grown_gold(amount: int, tier: int) -> int:
	return roundi(amount * (1.0 + GOLD_PER_TIER * (clampi(tier, 1, Villain.TIERS) - 1)))


## The Spoils of beating [param villain], met at the Rank of a Node of [param rank], in a
## Stage of [param tier], drawn from [param random].
static func roll(rank: StageMap.Kind, tier: int, villain: Villain, random: RunRandom) -> Spoils:
	var made: Spoils = Spoils.new()
	var lowest: int = grown_gold(GOLD[rank].x, tier)
	var highest: int = grown_gold(GOLD[rank].y, tier)
	made.gold = lowest + random.pick(RunRandom.SPOILS_GOLD, highest - lowest + 1)
	var tickets: Array[MmRunCard] = []
	# One even ticket for each copy in the deck, never a basic land (ADR 0039).
	for run_card: MmRunCard in villain.setup_for_tier(tier).deck:
		if not run_card.base.supertypes.has(MmCardTypes.Supertype.BASIC):
			tickets.append(run_card)
	for index: int in mini(_card_count(rank, random), tickets.size()):
		var drawn: MmRunCard = tickets.pop_at(random.pick(RunRandom.SPOILS_CARDS, tickets.size()))
		var copy: MmRunCard = MmRunCard.new()
		copy.base = drawn.base
		made.cards.append(copy)
	if _pays_an_item(rank, random):
		_load_items()
		made.item = _draw_item(rank, tier, random, _potions, _mods, _armor)
	return made


## The Spoils of beating [param villain], a Unique Villain met through a Dilemma, at
## [param tier] (milestone 27): an Elite's gold at the Tier, no cards, since The Doppelganger's
## are the Hero's own, and every time one of the Items only it gives (Villain.spoils), drawn
## evenly, such as its Unique Mod.
static func roll_unique(tier: int, villain: Villain, random: RunRandom) -> Spoils:
	var made: Spoils = Spoils.new()
	var lowest: int = grown_gold(GOLD[StageMap.Kind.ELITE].x, tier)
	var highest: int = grown_gold(GOLD[StageMap.Kind.ELITE].y, tier)
	made.gold = lowest + random.pick(RunRandom.SPOILS_GOLD, highest - lowest + 1)
	if not villain.spoils.is_empty():
		made.item = villain.spoils[random.pick(RunRandom.SPOILS_ITEM, villain.spoils.size())]
	return made


## The Item a win at [param rank] in a Stage of [param tier] pays, drawn from [param random]
## among [param potions], [param mods] and [param armor], or null when it pays none: the part of
## roll() that pays an Item, given what it may be.
static func roll_item(rank: StageMap.Kind, tier: int, random: RunRandom, potions: Array[MmCardDefinition],
		mods: Array[Mod], armor: Array[Armor]) -> Resource:
	if not _pays_an_item(rank, random):
		return null
	return _draw_item(rank, tier, random, potions, mods, armor)


static func _load_items() -> void:
	if _is_loaded:
		return
	_potions = ContentPotions.all()
	_mods = ContentMods.all()
	_armor = ContentArmor.all()
	_is_loaded = true


## Whether a win at [param rank] pays an Item, by ITEM_CHANCE.
static func _pays_an_item(rank: StageMap.Kind, random: RunRandom) -> bool:
	return random.pick(RunRandom.SPOILS_ITEM, 100) < ITEM_CHANCE[rank]


static func _draw_item(rank: StageMap.Kind, tier: int, random: RunRandom, potions: Array[MmCardDefinition],
		mods: Array[Mod], armor: Array[Armor]) -> Resource:
	var kinds: Dictionary[ItemRoll.Kind, int] = ItemRoll.CHANCES if rank == StageMap.Kind.BOSS else LESSER_ITEM_KINDS
	return ItemRoll.draw(clampi(tier, 1, Villain.TIERS), random, RunRandom.SPOILS_ITEM, potions, mods, armor, kinds)


## How many cards a win at [param rank] pays, from 1 to 3, by CARD_ODDS.
static func _card_count(rank: StageMap.Kind, random: RunRandom) -> int:
	var tenth: int = random.pick(RunRandom.SPOILS_CARDS, 10)
	var odds: Array = CARD_ODDS[rank]
	for index: int in odds.size():
		tenth -= odds[index]
		if tenth < 0:
			return index + 1
	return odds.size()
