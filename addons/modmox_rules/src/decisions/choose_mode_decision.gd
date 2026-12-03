class_name ChooseModeDecision
extends MmPendingDecision
## The caster chooses the mode of the modal spell being cast (CR 601.2b), or the controller
## the mode of the modal triggered ability being put on the stack (CR 603.3c), before its
## targets. Only modes whose targets could all be chosen are offered (CR 700.2a), and it is
## asked only when there are two or more; one is chosen without asking. Answer: the index
## of the chosen entry in [member modes]. A spell that may choose more than one, as "Choose
## one or both —" (engine ADR 0046's addendum), is answered instead with an Array of the
## entries chosen, at least one and at most [member most], each once (CR 700.2d), in any
## order.

var stack_object_id: int
## The modes that may be chosen, as indexes into the spell's modes, in order.
var modes: Array[int]
## For each entry of [member modes]: everything its targets could be, so a player can see
## what each mode would reach. Each entry is an Array of MmReference.
var mode_targets: Array[Array]
## How many modes may be chosen: 1 for "Choose one —", answered with one entry's index, and
## more for "Choose one or both —", answered with an Array of entries.
var most: int = 1


func _init(deciding_player_id: int, object_id: int, choosable: Array[int], targets_of_each: Array[Array],
		most_chosen: int = 1) -> void:
	super(deciding_player_id)
	stack_object_id = object_id
	modes = choosable.duplicate()
	mode_targets = targets_of_each.duplicate()
	most = most_chosen


## The modes of [param modes] that [param player_id] may choose for stack object
## [param object_id], each with what its targets could be in [param context], or null when
## none may. CR 700.2a: a mode can't be chosen if any of its targets can't be.
## [param most_chosen] is how many may be chosen.
static func of(state: MmGameState, player_id: int, object_id: int, modes: Array[AbilityMode],
		context: MmEffectContext, most_chosen: int = 1) -> ChooseModeDecision:
	var choosable: Array[int] = []
	var reach: Array[Array] = []
	for mode_index: int in modes.size():
		var reachable: Array[MmReference] = []
		var is_choosable: bool = true
		for requirement: TargetRequirement in modes[mode_index].targets:
			var legal: Array[MmReference] = requirement.legal_targets(state, context)
			if not requirement.can_be_chosen(state, context):
				is_choosable = false
			reachable.append_array(legal)
		if is_choosable:
			choosable.append(mode_index)
			reach.append(reachable)
	if choosable.is_empty():
		return null
	return new(player_id, object_id, choosable, reach, most_chosen)


## Whether more than one mode may be chosen, so the answer is an Array of entries.
func may_choose_more_than_one() -> bool:
	return most > 1


## The indexes into the spell's modes that an already-validated [param answer] chooses, in
## printed order.
func chosen_modes(answer: Variant) -> Array[int]:
	var chosen: Array[int] = []
	if may_choose_more_than_one():
		for entry: Variant in answer as Array:
			chosen.append(modes[entry as int])
	else:
		chosen.append(modes[answer as int])
	chosen.sort()
	return chosen


func validate(answer: Variant) -> String:
	if not may_choose_more_than_one():
		return _check_choice(answer, modes.size())
	if typeof(answer) != TYPE_ARRAY:
		return "Expected a list of the modes chosen, got %s." % type_string(typeof(answer))
	var entries: Array = answer
	if entries.is_empty() or entries.size() > most:
		return "Choose from 1 to %d modes, not %d." % [most, entries.size()]
	var seen: Dictionary[int, bool] = {}
	for entry: Variant in entries:
		var error: String = _check_choice(entry, modes.size())
		if error != "":
			return error
		if seen.has(entry as int):
			return "Mode %d was chosen twice." % (entry as int)  # CR 700.2d
		seen[entry as int] = true
	return ""


func describe() -> String:
	return "player %d: choose the mode of object %d (%d modes)" % [player_id, stack_object_id, modes.size()]
