class_name DivisionChosenEvent
extends MmEvent
## What a spell or ability divides among its targets is divided as it is cast (CR 601.2d,
## engine ADR 0115): each target's share, kept in the place of that target.

var object_id: int
## The place of the first target it is divided among.
var first_place: int
var shares: Array[int]


func _init(stack_object_id: int, place: int, divided: Array[int]) -> void:
	object_id = stack_object_id
	first_place = place
	shares = divided.duplicate()


func apply(state: MmGameState) -> void:
	state.object(object_id).set_divided_shares(first_place, shares)


func describe() -> String:
	return "DIVISION CHOSEN: object %d from place %d %s" % [object_id, first_place, shares]
