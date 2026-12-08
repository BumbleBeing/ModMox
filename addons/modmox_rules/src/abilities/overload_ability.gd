class_name OverloadAbility
extends StaticAbility
## The keyword "Overload [cost]" (CR 702.96a, engine ADR 0126): "You may choose to pay [cost]
## rather than pay this spell's mana cost" and "If you chose to pay this spell's overload
## cost, change its text by replacing all instances of the word 'target' with the word
## 'each.'" Its instant or sorcery is offered a second cast from the hand, after the first,
## as a card with bestow is, for [member mana_cost], an alternative cost (CR 118.9) that cost
## reductions take mana off as they do a mana cost, and an additional cost is paid with. That
## one spell is overloaded (MmGameObject.is_overloaded): its characteristics have its spell
## ability's every target made "each" by OverloadRules, as an OverloadModification makes a
## card's for good, so it chooses no targets (CR 702.96b). The card itself is unchanged, and
## its mana value is its mana cost's (CR 118.9c, 202.3). It does nothing on the battlefield.
# Later: overload from another zone than the hand, and an overloaded cast that also pays the
# other choice of an additional cost, such as kicker, once a card can do either.

## The overload cost, paid instead of the mana cost.
@export var mana_cost: MmManaCost = null


func describe() -> String:
	return "overload"
