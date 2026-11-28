extends MmAgent
## A test Agent that casts every spell it may from its hand, paying with the first way
## offered, and otherwise plays like Scenario.autoplay().

const Scenario := preload("res://addons/modmox_rules/tests/support/scenario.gd")


func answer(decision: MmPendingDecision, view: MmPlayerView, _source: MmSimulationSource) -> Variant:
	if decision is PayManaDecision:
		return 0
	var priority: PriorityDecision = decision as PriorityDecision
	if priority != null:
		for index: int in priority.actions.size():
			var cast: CastSpellAction = priority.actions[index] as CastSpellAction
			if cast != null and _is_in_hand(view, cast.object_id):
				return index
	return Scenario.default_answer(decision, false)


func _is_in_hand(view: MmPlayerView, object_id: int) -> bool:
	for card: MmObjectView in view.hand:
		if card.id == object_id:
			return true
	return false
