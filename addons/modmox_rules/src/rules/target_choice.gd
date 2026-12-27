class_name TargetChoice
extends RefCounted
## Choosing the targets of one target requirement as a spell or ability is put on the stack
## (CR 601.2c, 603.3d), shared by casting, activating and stacking triggers. A plain
## requirement asks for one target; an "up to" one asks for any number up to its most. With
## nothing to choose, a trigger's "up to" is not asked, while a cast's or an activation's
## still is, so its player confirms choosing none or cancels (ADR 0014). Each target chosen
## goes in its own place in the stack object's targets (ADR 0014). What a requirement divides
## among its targets is divided once they are chosen, as a spell is cast or a triggered
## ability put on the stack (CR 601.2d, 603.3d, engine ADR 0115).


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
		if most == 0 and not asks_with_nothing_to_choose:
			return null  # Engine ADR 0115's second addendum: nothing to divide chooses none, unasked.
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


## CR 601.2d, 603.3d, engine ADR 0115: once requirement [param index]'s targets are chosen,
## what it divides is read. One target is given it all now, unasked, and no target divides
## nothing. Returns the amount to ask how to divide, with two targets or more, or -1.
static func begin_division(state: MmGameState, stack_object_id: int, requirements: Array[TargetRequirement],
		index: int, context: MmEffectContext) -> int:
	var requirement: TargetRequirement = requirements[index]
	if requirement.divided == null:
		return -1
	var amount: int = maxi(requirement.divided.evaluate(state, context), 0)
	var chosen: Array[MmReference] = _chosen_targets(state, stack_object_id, requirements, index)
	if chosen.size() == 1:
		state.perform(DivisionChosenEvent.new(stack_object_id, TargetRequirement.first_place(requirements, index), [amount]))
	return amount if chosen.size() > 1 else -1


## The decision asking [param player_id] how to divide [param amount] among the targets
## requirement [param index] chose, for a stack object that does [param effects]: damage or
## counters, the counters' kind, and how much is lethal to each target.
static func division_decision(state: MmGameState, player_id: int, stack_object_id: int,
		requirements: Array[TargetRequirement], index: int, amount: int, effects: Array[MmEffect]) -> DivideAmongTargetsDecision:
	var chosen: Array[MmReference] = _chosen_targets(state, stack_object_id, requirements, index)
	var is_damage: bool = false
	var kind: MmCounter.Kind = MmCounter.Kind.PLUS_ONE_PLUS_ONE
	for effect: MmEffect in effects:
		is_damage = is_damage or (effect is DealDamageEffect and (effect as DealDamageEffect).is_divided)
		if effect is PutCountersEffect and (effect as PutCountersEffect).is_divided:
			kind = (effect as PutCountersEffect).kind
	var lethal: Array[int] = []
	if is_damage:
		for target: MmReference in chosen:
			if target.is_player():
				# CR 704.5a, engine ADR 0115's third addendum: a player with 0 life or less
				# loses, so what is lethal to them is the life they have.
				lethal.append(maxi(state.player(target.id).life, 1))
				continue
			var creature: MmGameObject = state.object(target.id)
			lethal.append(maxi(state.characteristics_of(creature).toughness - creature.damage_marked, 1))
	return DivideAmongTargetsDecision.new(player_id, stack_object_id, index, amount, chosen, is_damage, lethal, kind)


## Performs the division an already-validated [param answer] to [param decision] makes: each
## target's share, kept in its place.
static func perform_division(state: MmGameState, decision: DivideAmongTargetsDecision, answer: Variant,
		requirements: Array[TargetRequirement]) -> void:
	var shares: Array[int] = []
	shares.assign(answer)
	state.perform(DivisionChosenEvent.new(decision.stack_object_id, TargetRequirement.first_place(requirements, decision.target_index), shares))


## The targets requirement [param index] chose, in order.
static func _chosen_targets(state: MmGameState, stack_object_id: int, requirements: Array[TargetRequirement],
		index: int) -> Array[MmReference]:
	var first: int = TargetRequirement.first_place(requirements, index)
	var targets: Array[MmReference] = state.object(stack_object_id).targets
	var chosen: Array[MmReference] = []
	for place: int in range(first, mini(first + requirements[index].place_count(), targets.size())):
		if targets[place] != null:
			chosen.append(targets[place])
	return chosen
