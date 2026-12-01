class_name OverloadedAmountsEvent
extends MmEvent
## An overloaded spell that would have divided among its targets reads, as it is cast, the
## whole it would have divided, which each object it finds gets all of (engine ADR 0115's
## addendum).

var object_id: int
## One for each overloaded requirement, by its number; 0 for one that divides nothing.
var amounts: Array[int]


func _init(stack_object_id: int, read: Array[int]) -> void:
	object_id = stack_object_id
	amounts = read.duplicate()


func apply(state: MmGameState) -> void:
	state.object(object_id).set_overloaded_amounts(amounts)


func describe() -> String:
	return "OVERLOADED AMOUNTS: object %d %s" % [object_id, amounts]
