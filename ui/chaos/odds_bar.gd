class_name OddsBar
extends RefCounted
## The Odds Bar (game glossary, game ADR 0129): what a Dilemma's Choice may bring, shown on its
## button under its words before it is made. It has a Part for each way the Choice may fall, in
## the Choice's order and as wide as its odds, which it shows when the Choice is left to chance;
## each Part holds a Chip for each of that fall's Consequences, an icon and a word or two, like
## ones that can be counted (two random cards lost) counted as one Chip, and is tinted by what
## its fall brings. This works it out; ChaosScreen draws it.

## What a Part or a Chip is tinted as: a gain, a loss, both, nothing, or a fight.
enum Tone { GOOD, BAD, MIXED, NEUTRAL, FIGHT }
## The icon a Chip is drawn with.
enum Look { GOLD, HEART, CARD, ITEM, MOD, NEXT_ENCOUNTER, FIGHT, NOTHING }

const MINUS: String = "−"
const NOTHING: String = "Nothing"
const FIGHT: String = "Fight"


## One Consequence of a fall, or like ones counted together.
class Chip:
	var look: Look = Look.NOTHING
	var tone: Tone = Tone.NEUTRAL
	## The gold given or taken, grown with the Tier, the Hearts, or the cards or Items counted:
	## more than 0 gains, less than 0 loses, and 0 for a Chip that names what it brings.
	var amount: int = 0
	## The words after its icon.
	var words: String = ""
	## The Item or Mod whose icon it is drawn with, or null for the Look's own.
	var item: Resource = null
	## What like Consequences share to be counted as this one, or "" when it is not counted.
	var counted_as: String = ""


## One way a Choice may fall.
class Part:
	var odds: int = 100
	var shows_odds: bool = false
	var tone: Tone = Tone.NEUTRAL
	var chips: Array[Chip] = []


## The Parts of [param choice]'s Odds Bar at [param tier], in the Choice's order.
static func parts_of(choice: DilemmaChoice, tier: int) -> Array[Part]:
	var parts: Array[Part] = []
	for fall: DilemmaFall in choice.falls:
		var part: Part = Part.new()
		part.odds = fall.odds if choice.is_left_to_chance() else 100
		part.shows_odds = choice.is_left_to_chance()
		part.chips = chips_of(fall, tier)
		part.tone = tone_of(part.chips)
		parts.append(part)
	return parts


## The Chips of [param fall] at [param tier]: one for each Consequence, like ones that can be
## counted counted as one, or one for nothing when it brings nothing.
static func chips_of(fall: DilemmaFall, tier: int) -> Array[Chip]:
	var chips: Array[Chip] = []
	for consequence: Consequence in fall.consequences:
		var made: Chip = _chip_of(consequence, tier)
		var same: Array = chips.filter(func(chip: Chip) -> bool:
			return made.counted_as != "" and chip.counted_as == made.counted_as)
		if same.is_empty():
			chips.append(made)
			continue
		var counted: Chip = same[0] as Chip
		counted.amount += made.amount
		counted.words = _signed(counted.amount)
		counted.tone = Tone.GOOD if counted.amount > 0 else Tone.BAD
	if chips.is_empty():
		var nothing: Chip = Chip.new()
		nothing.words = NOTHING
		chips.append(nothing)
	return chips


## What [param chips] bring together: a fight above all, then a gain, a loss, both, or nothing.
static func tone_of(chips: Array[Chip]) -> Tone:
	var tones: Array = chips.map(func(chip: Chip) -> Tone: return chip.tone)
	if tones.has(Tone.FIGHT):
		return Tone.FIGHT
	if tones.has(Tone.GOOD) and tones.has(Tone.BAD):
		return Tone.MIXED
	if tones.has(Tone.GOOD):
		return Tone.GOOD
	if tones.has(Tone.BAD):
		return Tone.BAD
	return Tone.NEUTRAL


static func _chip_of(consequence: Consequence, tier: int) -> Chip:
	var chip: Chip = Chip.new()
	match consequence.kind:
		Consequence.Kind.GOLD:
			chip.look = Look.GOLD
			chip.amount = signi(consequence.amount) * SpoilsRoll.grown_gold(absi(consequence.amount), tier)
			chip.counted_as = "gold"
		Consequence.Kind.HEARTS:
			chip.look = Look.HEART
			chip.amount = consequence.amount
			chip.counted_as = "hearts"
		Consequence.Kind.CARD_GAINED:
			chip.look = Look.CARD
			if consequence.card != null:
				chip.words = consequence.card.name
				chip.tone = Tone.GOOD
				return chip
			chip.amount = 1
			chip.counted_as = "card gained"
		Consequence.Kind.CARD_LOST:
			chip.look = Look.CARD
			chip.amount = -1
			chip.counted_as = "card picked" if consequence.is_picked else "card lost"
		Consequence.Kind.ITEM_GAINED:
			chip.look = Look.ITEM
			chip.item = consequence.item
			if consequence.item != null:
				chip.words = str(consequence.item.get("name"))
				chip.tone = Tone.GOOD
				return chip
			chip.amount = 1
			chip.counted_as = "item gained"
		Consequence.Kind.ITEM_LOST:
			chip.look = Look.ITEM
			chip.item = consequence.item
			chip.words = MINUS + str(consequence.item.get("name"))
			chip.tone = Tone.BAD
			return chip
		Consequence.Kind.MOD_ON_CARD:
			chip.look = Look.MOD
			chip.item = consequence.mod
			chip.words = consequence.mod.name
			chip.tone = Tone.BAD if consequence.mod.is_hex else Tone.GOOD
			return chip
		Consequence.Kind.NEXT_ENCOUNTER:
			chip.look = Look.NEXT_ENCOUNTER
			chip.words = _condition_words(consequence.starting_condition)
			chip.tone = _condition_tone(consequence.starting_condition)
			return chip
		Consequence.Kind.FIGHT:
			chip.look = Look.FIGHT
			chip.words = FIGHT
			chip.tone = Tone.FIGHT
			return chip
	chip.words = _signed(chip.amount)
	chip.tone = Tone.GOOD if chip.amount > 0 else Tone.BAD
	return chip


## [param amount] with its sign: "+35" or "−25".
static func _signed(amount: int) -> String:
	return ("+%d" if amount > 0 else MINUS + "%d") % absi(amount)


static func _condition_words(condition: StartingCondition) -> String:
	if condition is LifeStartingCondition:
		return "%s life" % _signed((condition as LifeStartingCondition).amount)
	if condition is OpeningHandStartingCondition:
		return "%s starting hand size" % _signed(-(condition as OpeningHandStartingCondition).fewer_cards)
	if condition is FreeMulliganStartingCondition:
		var amount: int = (condition as FreeMulliganStartingCondition).amount
		return "%s %s" % [_signed(amount), "mulligan" if amount == 1 else "mulligans"]
	if condition is EmblemStartingCondition:
		return (condition as EmblemStartingCondition).emblem.name
	# A kind with no words yet shows as its class name, as StartingConditionText's fallback does.
	return "[%s]" % condition.get_script().get_global_name()


static func _condition_tone(condition: StartingCondition) -> Tone:
	if condition is LifeStartingCondition:
		return Tone.GOOD if (condition as LifeStartingCondition).amount > 0 else Tone.BAD
	if condition is OpeningHandStartingCondition:
		return Tone.BAD
	return Tone.GOOD
