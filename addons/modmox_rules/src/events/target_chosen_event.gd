class_name TargetChosenEvent
extends MmEvent
## One target of a spell or ability on the stack is chosen (CR 601.2c), for one place of its
## targets: a requirement takes a place for each target it may choose (ADR 0014). A Game
## Object chosen records that it has become the target of a spell or ability of that
## stack object's controller this turn (engine ADR 0062's addendum).

var object_id: int
## The place in the stack object's targets, not the requirement's index.
var target_index: int
var target: MmReference
## Whether the target is a Game Object that had not yet become the target of a spell or
## ability of the stack object's controller this Game Turn, set when the event is applied:
## "for the first time each turn" (BecomesTargetTrigger.is_first_time_each_turn). False for
## a player.
var is_first_this_turn: bool = false


func _init(stack_object_id: int, requirement_index: int, chosen: MmReference) -> void:
	object_id = stack_object_id
	target_index = requirement_index
	target = chosen


func apply(state: MmGameState) -> void:
	var stack_object: MmGameObject = state.object(object_id)
	stack_object.set_target(target_index, target)
	if not target.is_object():
		return
	var targeted: MmGameObject = state.object(target.id)
	if targeted == null:
		return
	is_first_this_turn = not targeted.was_targeted_by_in(stack_object.controller_id, state.game_turn)
	targeted.record_targeted(stack_object.controller_id, state.game_turn)


func describe() -> String:
	return "TARGET CHOSEN: object %d target %d is %s" % [object_id, target_index, target.describe()]
