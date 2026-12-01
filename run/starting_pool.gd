class_name StartingPool
extends RefCounted
## The Starting Pool (game glossary, milestone 22): every card a new run's Collection can be
## dealt from, in a list for each group: each of the five colors, colorless, multicolored and
## the nonbasic lands. Each is authored as a list in content/starting_pool/ named for its
## group ("red.txt"), in the Store Pools' format (ContentStorePools): one card to a line, its
## path under content/cards/, with blank lines and lines that begin with "#" skipped. It never
## holds a basic land, a Mythic or a Power-9 card (test_starting_pool_content.gd).
##
## The deal is 90 cards, from a stream of its own of the Run Seed, each with its Rarity rolled
## at ODDS: first HEAD_START from the Hero Color's list, a Rarity that list lacks falling to
## the next lower (RarityOdds.nearest()), then the rest from the whole Pool, the Hero Color's
## list and the lands included, every card of the rolled Rarity as likely as any other, so a
## bigger group comes up more often. A Hero with no Hero Color is dealt all 90 from the whole
## Pool. There is no limit on copies of one card.
## Later (milestone 36): Achievements add cards to the Pool.

## The groups, each a list: the five colors in WUBRG order, so a Hero Color is its group's
## place here, then colorless, multicolored and the nonbasic lands.
const GROUPS: Array[String] = ["white", "blue", "black", "red", "green", "colorless", "multicolored", "lands"]
const FILE: String = "res://content/starting_pool/%s.txt"
## How many cards a deal is, and how many of them come first from the Hero Color's list.
const DEAL: int = 90
const HEAD_START: int = 15
## The chance in a hundred of a Common, an Uncommon and a Rare: Rarities 0 to 2.
const ODDS: Array[int] = [60, 33, 7]

var _lists: Dictionary[String, Array] = {}


## A Pool of [param lists], each group's cards by its name; a group not named is empty.
func _init(lists: Dictionary[String, Array] = {}) -> void:
	for group: String in GROUPS:
		var cards: Array[MmCardDefinition] = []
		for card: MmCardDefinition in lists.get(group, []):
			cards.append(card)
		_lists[group] = cards


## The Starting Pool authored in Content.
static func of_content() -> StartingPool:
	var lists: Dictionary[String, Array] = {}
	for group: String in GROUPS:
		var cards: Array[MmCardDefinition] = []
		for line: String in lines_of(group):
			cards.append(load(ContentStorePools.CARDS % line) as MmCardDefinition)
		lists[group] = cards
	return StartingPool.new(lists)


## The lines of [param group]'s list in Content that name a card, or none if it has no list.
static func lines_of(group: String) -> Array[String]:
	var path: String = FILE % group
	if not FileAccess.file_exists(path):
		return []
	return ContentStorePools.lines_in(FileAccess.get_file_as_string(path))


## The group [param definition] belongs to, by what it has printed: "lands" for a land, a
## color's name for a card of one color, "multicolored" for one of two or more, and
## "colorless" for one of none.
static func group_of(definition: MmCardDefinition) -> String:
	if definition.card_types.has(MmCardTypes.CardType.LAND):
		return "lands"
	var colors: Array[MmCardTypes.CardColor] = MmCharacteristics.printed(definition).colors
	if colors.size() > 1:
		return "multicolored"
	if colors.is_empty():
		return "colorless"
	return GROUPS[colors[0]]


## The group of [param hero]'s Hero Color, or "" for a Hero with none.
static func group_of_hero(hero: NamedHero) -> String:
	return GROUPS[hero.hero_color] if hero.has_hero_color() else ""


## The cards of [param group]'s list, in the order listed.
func list(group: String) -> Array[MmCardDefinition]:
	var cards: Array[MmCardDefinition] = []
	cards.assign(_lists.get(group, []))
	return cards


## Every card of the Pool, list by list in GROUPS's order.
func cards() -> Array[MmCardDefinition]:
	var every: Array[MmCardDefinition] = []
	for group: String in GROUPS:
		every.append_array(list(group))
	return every


## The 90 cards [param hero] is dealt from [param random]'s Starting Pool stream, the head
## start first.
func deal(hero: NamedHero, random: RunRandom) -> Array[MmCardDefinition]:
	var dealt: Array[MmCardDefinition] = []
	var own: Array[MmCardDefinition] = list(group_of_hero(hero))
	if not own.is_empty():
		for count: int in HEAD_START:
			dealt.append(_draw(own, random))
	var whole: Array[MmCardDefinition] = cards()
	while dealt.size() < DEAL and not whole.is_empty():
		dealt.append(_draw(whole, random))
	return dealt


## One of [param from]: its Rarity rolled at ODDS, or the nearest [param from] holds, then
## one of that Rarity drawn evenly.
static func _draw(from: Array[MmCardDefinition], random: RunRandom) -> MmCardDefinition:
	var held: Array[int] = []
	for card: MmCardDefinition in from:
		if not held.has(card.rarity):
			held.append(card.rarity)
	var rarity: int = RarityOdds.nearest(_roll(random), held)
	var of_rarity: Array[MmCardDefinition] = []
	of_rarity.assign(from.filter(func(card: MmCardDefinition) -> bool: return card.rarity == rarity))
	return of_rarity[random.pick(RunRandom.STARTING_POOL, of_rarity.size())]


## A Rarity from 0 (Common) to 2 (Rare), rolled at ODDS.
static func _roll(random: RunRandom) -> int:
	var chance: int = random.pick(RunRandom.STARTING_POOL, 100)
	for rarity: int in ODDS.size():
		chance -= ODDS[rarity]
		if chance < 0:
			return rarity
	return ODDS.size() - 1
