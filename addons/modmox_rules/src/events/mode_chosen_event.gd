class_name ModeChosenEvent
extends MmEvent
## The modes of a modal spell or modal triggered ability on the stack are chosen (CR 601.2b,
## 603.3c, 700.2a): one, or for a spell that may choose more, each chosen (engine ADR 0046's
## addendum), kept in printed order.

var object_id: int
## The modes chosen, in printed order.
var mode_indexes: Array[int]


func _init(stack_object_id: int, chosen_modes: Array[int]) -> void:
	object_id = stack_object_id
	mode_indexes = chosen_modes.duplicate()
	mode_indexes.sort()  # CR 608.2c: followed in the order printed, whatever order they were given in.


func apply(state: MmGameState) -> void:
	state.object(object_id).set_chosen_modes(mode_indexes)


func describe() -> String:
	return "MODE CHOSEN: object %d modes %s" % [object_id, mode_indexes]
