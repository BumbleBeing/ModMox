class_name Dilemma
extends Resource
## What a Chaos Node holds (game glossary, milestone 27, game ADR 0110), authored in
## content/dilemmas/ with /add-dilemma: a title, a picture, words telling what is happening,
## and one, two or three Choices, each ending the Dilemma. It may name the Tiers it is drawn
## at, and is Common or Rare, a Rare one drawn a quarter as often as a Common one.
##
## Saved files leave out values equal to these defaults, so never change a default once
## Dilemmas exist; add a new property instead.

const MOST_CHOICES: int = 3

@export var title: String = ""
## A Magic card's name, for its art, or "" when its picture is a Portrait.
@export var art: String = ""
## A Villain, for its Portrait, or null when its picture is a card's art. The Doppelganger's is
## the Hero's own, flipped and darkened.
@export var portrait: Villain = null
## What is happening. It may name an amount of gold only through a stand-in, such as {stake},
## which the game fills with the grown amount.
@export_multiline var words: String = ""
@export var choices: Array[DilemmaChoice] = []
## The Tiers it may be drawn at, or none for every Tier.
@export var tiers: Array[int] = []
@export var is_rare: bool = false
## Each stand-in its words and its falls' words may hold, by name, with its Tier 1 amount of
## gold, filled in grown with the Tier as the Spoils' gold is.
@export var stand_ins: Dictionary[String, int] = {}


## Whether it may be drawn at [param tier].
func is_allowed_at(tier: int) -> bool:
	return tiers.is_empty() or tiers.has(tier)


## [param text], one of its words, with each stand-in filled with its amount grown to
## [param tier].
func fill(text: String, tier: int) -> String:
	var amounts: Dictionary = {}
	for stand_in: String in stand_ins:
		amounts[stand_in] = str(SpoilsRoll.grown_gold(stand_ins[stand_in], tier))
	return text.format(amounts)


## Whether any of its Choices offers an encounter with a Unique Villain, which keeps the Deckbox
## open (ADR 0110).
func offers_a_fight() -> bool:
	for choice: DilemmaChoice in choices:
		for consequence: Consequence in choice.every_consequence():
			if consequence.kind == Consequence.Kind.FIGHT:
				return true
	return false


## What is wrong with this Dilemma's shape, one reason to an entry, or nothing (DR11).
func problems() -> Array[String]:
	var found: Array[String] = []
	if title.strip_edges() == "":
		found.append("A Dilemma needs a title.")
	if words.strip_edges() == "":
		found.append("A Dilemma needs words telling what is happening.")
	if choices.is_empty() or choices.size() > MOST_CHOICES:
		found.append("A Dilemma has one, two or three Choices, not %d." % choices.size())
	if art == "" and portrait == null:
		found.append("A Dilemma's picture names a card, for its art, or a Villain, for its Portrait.")
	if art != "" and portrait != null:
		found.append("A Dilemma's picture is a card's art or a Portrait, not both.")
	for tier: int in tiers:
		if tier < 1 or tier > Villain.TIERS:
			found.append("There is no Tier %d." % tier)
	found.append_array(_stand_in_problems(words))
	for index: int in choices.size():
		var choice: DilemmaChoice = choices[index]
		if choice == null:
			found.append("Choice %d is missing." % (index + 1))
			continue
		found.append_array(_choice_problems(choice, index + 1))
	return found


func _choice_problems(choice: DilemmaChoice, number: int) -> Array[String]:
	var found: Array[String] = []
	if choice.words.strip_edges() == "":
		found.append("Choice %d needs words." % number)
	if choice.falls.is_empty():
		found.append("Choice %d needs what happened after it." % number)
		return found
	var odds: int = 0
	for fall: DilemmaFall in choice.falls:
		if fall == null:
			found.append("Choice %d has a fall missing." % number)
			continue
		odds += fall.odds
		if fall.words.strip_edges() == "":
			found.append("Choice %d needs words telling what happened." % number)
		if fall.button.strip_edges() == "":
			found.append("Choice %d needs the word on its button." % number)
		if fall.art != "" and fall.portrait != null:
			found.append("Choice %d's picture is a card's art or a Portrait, not both." % number)
		found.append_array(_stand_in_problems(fall.words))
		for consequence: Consequence in fall.consequences:
			if consequence == null:
				found.append("Choice %d has a Consequence missing." % number)
				continue
			for problem: String in consequence.problems():
				found.append("Choice %d: %s" % [number, problem])
			if not is_rare and _is_unique_mod(consequence):
				found.append("Choice %d: a Unique Mod is won only from a Rare Dilemma or a Unique Villain." % number)
	if choice.falls.size() > 1 and odds != 100:
		found.append("Choice %d's odds add up to %d, not 100." % [number, odds])
	return found


func _stand_in_problems(text: String) -> Array[String]:
	var found: Array[String] = []
	var named: RegEx = RegEx.create_from_string("\\{([a-z_]+)\\}")
	for each: RegExMatch in named.search_all(text):
		if not stand_ins.has(each.get_string(1)):
			found.append("The stand-in {%s} has no amount." % each.get_string(1))
	return found


static func _is_unique_mod(consequence: Consequence) -> bool:
	var mod: Mod = consequence.item as Mod if consequence.item is Mod else consequence.mod
	return mod != null and mod.rarity == Mod.Rarity.UNIQUE
