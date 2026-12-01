class_name KickerAbility
extends AdditionalCostAbility
## The keyword "Kicker [cost]" (CR 702.33a): "You may pay an additional [cost] as you cast
## this spell." An optional additional cost (engine ADR 0086's third addendum) paid in mana:
## its card is offered a second cast from the hand that adds [member mana_cost] to the mana
## cost (CR 601.2f), after the first, which pays nothing more. A spell cast that way is
## kicked (CR 702.33d), as "If it was kicked" asks (AdditionalCostPaidCondition). Its mana
## value is still its mana cost's (CR 202.3). Authored with its [member mana_cost] alone.
# Later: kicker with costs besides mana, and multikicker (CR 702.33c), once a card has one.

## The kicker cost.
@export var mana_cost: MmManaCost = null


func _init() -> void:
	is_optional = true


func describe() -> String:
	return "kicker"


## The kicker's mana for [param other], the kicked cast, and none for the first.
func mana_for(other: bool) -> MmManaCost:
	return mana_cost if other else null
