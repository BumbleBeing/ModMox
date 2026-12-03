class_name FlashbackAbility
extends StaticAbility
## The keyword "Flashback [cost]" (CR 702.34a): its card may be cast from its owner's
## graveyard by paying this cost instead of its mana cost (an alternative cost, CR 118.9),
## with its card type's usual timing. Cast that way, it is exiled instead of going anywhere
## else whenever it would leave the stack. The cost is [member mana_cost], null when it has
## no mana in it (Group Project's "Tap three untapped creatures you control"), and
## [member costs], paid once the mana is (CR 601.2h), as an activated ability's are.
## With [member adds_mana_cost] it is "Flashback—[mana_cost] plus its mana cost", as the
## Echoic Mod gives: the card's mana cost as it reads now with [member mana_cost] added, as
## Snapcaster Mage's "The flashback cost is equal to its mana cost" is with nothing added. A
## card with no mana cost can't be cast that way (CR 118.6, engine ADR 0048's addendum).
## A card with more than one flashback may be cast with any of them (CR 118.9), each its own
## cast from the graveyard (engine ADR 0048's addendum).

## The mana part of the flashback cost, or with [member adds_mana_cost] the mana added to the
## card's mana cost. Null when it has none.
@export var mana_cost: MmManaCost = null
## Every other part of the flashback cost, such as "Pay 3 life".
@export var costs: Array[MmCost] = []
## "[mana_cost] plus its mana cost": the card's own mana cost is part of the flashback cost.
@export var adds_mana_cost: bool = false


## The mana part of the flashback cost of a card whose mana cost is [param card_mana_cost],
## or null when it has none.
func mana_for(card_mana_cost: MmManaCost) -> MmManaCost:
	if not adds_mana_cost:
		return mana_cost
	return card_mana_cost.plus(mana_cost)


## Whether the card, with [param card_mana_cost], can be cast this way: not one with no mana
## cost when the flashback cost is made from it (CR 118.6).
func can_be_cast_with(card_mana_cost: MmManaCost) -> bool:
	return not adds_mana_cost or card_mana_cost != null


func describe() -> String:
	return "flashback (%d other costs)" % costs.size()
