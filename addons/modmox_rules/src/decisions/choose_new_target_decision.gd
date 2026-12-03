class_name ChooseNewTargetDecision
extends ChooseTargetDecision
## "You may choose new targets for the copy" (CR 707.10c): the controller of [member
## stack_object_id], a copy of a spell just put on the stack, keeps or changes the target in
## its place [member place], one of requirement [member target_index]'s. [member candidates]
## holds every legal target, in TargetRequirement.legal_targets() order, and the target it
## has now, at [member kept], which may be kept even if it is no longer legal. Answer: the
## index of the chosen entry in [member candidates]; [member kept] keeps it.

## The place in the copy's targets this asks about, not the requirement's index.
var place: int
## The index in [member candidates] of the copy's target now.
var kept: int


func _init(deciding_player_id: int, copy_id: int, requirement_index: int, target_place: int,
		legal: Array[MmReference], current: MmReference) -> void:
	var choices: Array[MmReference] = legal.duplicate()
	var at: int = -1
	for index: int in choices.size():
		if choices[index].equals(current):
			at = index
	if at == -1:
		choices.push_front(current)
		at = 0
	super(deciding_player_id, copy_id, requirement_index, choices)
	place = target_place
	kept = at


func describe() -> String:
	return "player %d: keep or change target %d of copy %d (%d candidates, keeping %d)" % [player_id, place,
		stack_object_id, candidates.size(), kept]
