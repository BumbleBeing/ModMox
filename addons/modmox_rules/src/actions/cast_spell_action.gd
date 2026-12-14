class_name CastSpellAction
extends MmAction
## Cast the card [member object_id] (CR 601), as its Adventure when [member as_adventure]
## (CR 715.3, engine ADR 0078), bestowed when [member is_bestowed] (CR 702.103a), for
## its alternative cost when [member is_for_alternative_cost] (CR 118.9, engine ADR 0093), or
## paying the other choice of its additional cost when [member is_for_other_additional_cost]
## (CR 601.2b, engine ADR 0086's second addendum), or overloaded when [member is_overloaded]
## (CR 702.96a, engine ADR 0126). From a graveyard, [member flashback_index] says which of its
## flashbacks it is cast with (CR 118.9, engine ADR 0048's addendum), or [member is_escaped]
## that it is cast for its escape cost instead (CR 702.138a, engine ADR 0131).

var object_id: int
var as_adventure: bool = false
## Cast for its bestow cost as an Aura spell (CR 702.103a, engine ADR 0089).
var is_bestowed: bool = false
## Cast from the hand for its AlternativeCostAbility's cost (CR 118.9, engine ADR 0093).
var is_for_alternative_cost: bool = false
## Cast from the hand paying the other choice of its AdditionalCostAbility, "or pay {3}"
## (CR 601.2b, engine ADR 0086's second addendum).
var is_for_other_additional_cost: bool = false
## Cast from a graveyard with its flashback of this index: its first, second and so on.
var flashback_index: int = 0
## Cast from the hand for its OverloadAbility's cost, every "target" made "each" (CR 702.96a,
## engine ADR 0126).
var is_overloaded: bool = false
## Cast from a graveyard for its EscapeAbility's cost (CR 702.138a, engine ADR 0131).
var is_escaped: bool = false


func _init(card_object_id: int, is_adventure: bool = false, bestowed: bool = false,
		for_alternative_cost: bool = false, for_other_additional_cost: bool = false, with_flashback_index: int = 0,
		overloaded: bool = false, escaped: bool = false) -> void:
	object_id = card_object_id
	as_adventure = is_adventure
	is_bestowed = bestowed
	is_for_alternative_cost = for_alternative_cost
	is_for_other_additional_cost = for_other_additional_cost
	flashback_index = with_flashback_index
	is_overloaded = overloaded
	is_escaped = escaped


func describe() -> String:
	return "cast %d%s%s%s%s%s%s%s" % [object_id, " as an Adventure" if as_adventure else "", " bestowed" if is_bestowed else "",
		" for its alternative cost" if is_for_alternative_cost else "",
		" for its other additional cost" if is_for_other_additional_cost else "",
		" with its flashback %d" % (flashback_index + 1) if flashback_index > 0 else "",
		" overloaded" if is_overloaded else "", " with escape" if is_escaped else ""]
