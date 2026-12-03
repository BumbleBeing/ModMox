extends RefCounted
## Dilemmas made in code for milestone 27's tests, and the Consequences they bring.

const BIG_GULP: String = "res://content/potions/big_gulp.tres"
const GRIZZLY_BEARS: String = "res://content/cards/alpha/grizzly_bears.tres"
const SHARP: String = "res://content/mods/sharp.tres"
const MUNDANE: String = "res://content/mods/mundane.tres"
const MIRRORING: String = "res://content/mods/mirroring.tres"


## A Dilemma titled [param title], its picture a card's art, with [param choices].
static func dilemma(title: String, choices: Array[DilemmaChoice]) -> Dilemma:
	var made: Dilemma = Dilemma.new()
	made.title = title
	made.art = "Jewel Thief"
	made.words = "Something happens on the road."
	made.choices = choices
	return made


## A Choice reading [param words] whose one fall brings [param consequences].
static func choice(words: String, consequences: Array[Consequence] = []) -> DilemmaChoice:
	return chance(words, [fall(100, consequences)])


## A Choice reading [param words] that leaves its Consequences to [param falls].
static func chance(words: String, falls: Array[DilemmaFall]) -> DilemmaChoice:
	var made: DilemmaChoice = DilemmaChoice.new()
	made.words = words
	made.falls = falls
	return made


## A fall of [param odds] bringing [param consequences].
static func fall(odds: int, consequences: Array[Consequence] = [], words: String = "It happened.") -> DilemmaFall:
	var made: DilemmaFall = DilemmaFall.new()
	made.odds = odds
	made.words = words
	made.consequences = consequences
	return made


static func gold(amount: int) -> Consequence:
	var made: Consequence = Consequence.new()
	made.kind = Consequence.Kind.GOLD
	made.amount = amount
	return made


static func hearts(amount: int) -> Consequence:
	var made: Consequence = Consequence.new()
	made.kind = Consequence.Kind.HEARTS
	made.amount = amount
	return made


## A card gained: [param card], or one drawn from the Tier's Store Pool when null.
static func card_gained(card: MmCardDefinition = null) -> Consequence:
	var made: Consequence = Consequence.new()
	made.kind = Consequence.Kind.CARD_GAINED
	made.card = card
	return made


static func card_lost(is_picked: bool = false) -> Consequence:
	var made: Consequence = Consequence.new()
	made.kind = Consequence.Kind.CARD_LOST
	made.is_picked = is_picked
	return made


## An Item gained: [param item], or one rolled as a Boss's Spoils Item is when null.
static func item_gained(item: Resource = null) -> Consequence:
	var made: Consequence = Consequence.new()
	made.kind = Consequence.Kind.ITEM_GAINED
	made.item = item
	return made


static func item_lost(item: Resource) -> Consequence:
	var made: Consequence = Consequence.new()
	made.kind = Consequence.Kind.ITEM_LOST
	made.item = item
	return made


static func mod_on_card(mod: Mod, is_picked: bool = false) -> Consequence:
	var made: Consequence = Consequence.new()
	made.kind = Consequence.Kind.MOD_ON_CARD
	made.mod = mod
	made.is_picked = is_picked
	return made


static func next_encounter(condition: StartingCondition) -> Consequence:
	var made: Consequence = Consequence.new()
	made.kind = Consequence.Kind.NEXT_ENCOUNTER
	made.starting_condition = condition
	return made


static func fight(villain: Villain) -> Consequence:
	var made: Consequence = Consequence.new()
	made.kind = Consequence.Kind.FIGHT
	made.villain = villain
	return made


static func more_life(amount: int) -> StartingCondition:
	var made: LifeStartingCondition = LifeStartingCondition.new()
	made.amount = amount
	return made


## [param dilemma] saved to a file of its own and loaded back, so that a Run Log or a saved run
## can name it by its path, as it names a Dilemma in Content.
static func saved(dilemma: Dilemma) -> Dilemma:
	var path: String = "user://test_dilemma_%s.tres" % ArtLibrary.card_key(dilemma.title)
	ResourceSaver.save(dilemma, path)
	return ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE) as Dilemma
