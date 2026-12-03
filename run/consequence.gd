class_name Consequence
extends Resource
## One gain or loss a Dilemma's Choice brings (game glossary), as one of the falls of that
## Choice says: gold, a Heart, a card, an Item, a Mod or Hex on a card, a Starting Condition for
## the next encounter, or a fight with a Unique Villain (milestone 27). Only these kinds are in
## the demo; any other waits until after it.
##
## Saved files leave out values equal to these defaults, so never change a default once
## Dilemmas exist; add a new property instead.

enum Kind { GOLD, HEARTS, CARD_GAINED, CARD_LOST, ITEM_GAINED, ITEM_LOST, MOD_ON_CARD, NEXT_ENCOUNTER, FIGHT }

@export var kind: Kind = Kind.GOLD
## Gold, written at its Tier 1 amount and grown with the Tier as the Spoils' gold is, or Hearts:
## more than 0 gains, less than 0 loses.
@export var amount: int = 0
## The card gained, or null for one drawn at random from the Tier's Store Pool.
@export var card: MmCardDefinition = null
## The Item gained or lost: a Potion, a Mod or an Armor. Null for an Item gained at random,
## rolled as a Boss's Spoils Item is.
@export var item: Resource = null
## The Mod or Hex put on a card.
@export var mod: Mod = null
## Whether the card lost, or given a Hex, is the Hero's pick from the Collection; otherwise it
## is random from the Active Deck. A Mod that is not a Hex lands only on a random card.
@export var is_picked: bool = false
## The Starting Condition held for the next encounter only.
@export var starting_condition: StartingCondition = null
## The Unique Villain fought.
@export var villain: Villain = null


## Whether this Consequence touches a card drawn at random as the Hero arrives (ADR 0110): a
## card lost or given a Mod or Hex at random from the Active Deck, or a card gained at random.
func is_random_card() -> bool:
	match kind:
		Kind.CARD_LOST, Kind.MOD_ON_CARD:
			return not is_picked
		Kind.CARD_GAINED:
			return card == null
	return false


## Whether this Consequence needs the Hero to pick a card from the Collection.
func needs_pick() -> bool:
	return is_picked and (kind == Kind.CARD_LOST or kind == Kind.MOD_ON_CARD)


## What is wrong with this Consequence's shape, one reason to an entry, or nothing.
func problems() -> Array[String]:
	var found: Array[String] = []
	match kind:
		Kind.GOLD, Kind.HEARTS:
			if amount == 0:
				found.append("A Consequence of gold or Hearts needs an amount.")
		Kind.ITEM_LOST:
			if item == null:
				found.append("An Item lost must be named.")
		Kind.MOD_ON_CARD:
			if mod == null:
				found.append("A Mod on a card must be named.")
			elif is_picked and not mod.is_hex:
				found.append("A Mod lands only on a random card; only a Hex may go on a card the Hero picks.")
		Kind.NEXT_ENCOUNTER:
			if starting_condition == null:
				found.append("A Starting Condition for the next encounter must be named.")
			else:
				found.append_array(starting_condition.problems())
		Kind.FIGHT:
			if villain == null:
				found.append("A fight must name its Unique Villain.")
	if item != null and not (item is Mod or item is Armor or item is MmCardDefinition):
		found.append("An Item is a Potion, a Mod or an Armor.")
	if item is Mod and (item as Mod).is_hex:
		found.append("A Hex is never held, so it is never gained or lost as an Item.")
	return found
