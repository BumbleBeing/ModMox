class_name TargetChoice
extends RefCounted
## Choosing the targets of one target requirement as a spell or ability is put on the stack
## (CR 601.2c, 603.3d), shared by casting, activating and stacking triggers. A plain
## requirement asks for one target; an "up to" one asks for any number up to its most. With
## nothing to choose, a trigger's "up to" is not asked, while a cast's or an activation's
## still is, so its player confirms choosing none or cancels (ADR 0014). Each target chosen
## goes in its own place in the stack object's targets (ADR 0014).


## The decision for requirement [param index] of [param requirements], or null when it is
## "up to", there is nothing to choose and [param asks_with_nothing_to_choose] is off, which
## chooses none.
static func decision_for(state: MmGameState, player_id: int, stack_object_id: int,
		requirements: Array[TargetRequirement], index: int, context: MmEffectContext,
		asks_with_nothing_to_choose: bool) -> MmPendingDecision:
	var requirement: TargetRequirement = requirements[index]
	var legal: Array[MmReference] = requirement.legal_targets(state, context)
	if requirement.is_other:
		legal = _besides_chosen(legal, state.object(stack_object_id))
	requirement.place_count()  # Asserts the requirement is one the engine can choose for.
	if not requirement.is_up_to:
		return ChooseTargetDecision.new(player_id, stack_object_id, index, legal)
	if legal.is_empty() and not asks_with_nothing_to_choose:
		return null
	var most: int = requirement.most_to_choose(legal.size())
	if requirement.divided != null:
		# CR 601.2d, engine ADR 0115: each target is given at least one of what is divided.
		most = mini(most, maxi(requirement.divided.evaluate(state, context), 0))
	return ChooseTargetsDecision.new(player_id, stack_object_id, index, legal, most, requirement.least)


## [param legal] without the targets already chosen for [param stack_object]: "any other
## target" (engine ADR 0014's fifth addendum).
static func _besides_chosen(legal: Array[MmReference], stack_object: MmGameObject) -> Array[MmReference]:
	if stack_object == null:
		return legal
	return legal.filter(func(candidate: MmReference) -> bool:
		return not stack_object.targets.any(func(chosen: MmReference) -> bool:
			return chosen != null and chosen.equals(candidate)))


## Performs the choice an already-validated [param answer] to [param decision] makes, one
## TargetChosenEvent for each target, each in its own place.
static func perform_answer(state: MmGameState, decision: MmPendingDecision, answer: Variant,
		requirements: Array[TargetRequirement]) -> void:
	var single: ChooseTargetDecision = decision as ChooseTargetDecision
	if single != null:
		var place: int = TargetRequirement.first_place(requirements, single.target_index)
		state.perform(TargetChosenEvent.new(single.stack_object_id, place, single.candidates[answer as int]))
		return
	var several: ChooseTargetsDecision = decision as ChooseTargetsDecision
	var first: int = TargetRequirement.first_place(requirements, several.target_index)
	var chosen: Array = answer
	for place: int in chosen.size():
		state.perform(TargetChosenEvent.new(several.stack_object_id, first + place, several.candidates[chosen[place] as int]))
