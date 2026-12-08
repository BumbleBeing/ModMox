class_name SacrificeTheRestEffect
extends MmEffect
## "Each player chooses a [filter] they control, then sacrifices the rest" (CR 701.21a), as
## Single Combat's: in turn order from the active player (CR 101.4), each player who
## controls more than one permanent matching [member filter] chooses the one they keep,
## knowing what was chosen before them, and then every other matching permanent is
## sacrificed, everyone's at once. A player who controls one keeps it without being asked.
## Each choice is the ChoosePermanentsDecision a SacrificeEffect asks, with purpose KEEP: the
## first as the effect begins, the second once it is answered (engine ADR 0088's addendum
## "each player keeping one and sacrificing the rest"), carrying the rest of what was kept
## before it as the decision's bound_ids (game ADR 0127). It is not destruction, so
## indestructible and regeneration never stop it. The filter is authored without "they
## control".
# Later: a third player's choice, once a game has more than two players (ADR 0001).

@export var filter: MmFilter


## The first player in turn order with a choice to make, asked which to keep.
func decision_as_it_begins(state: MmGameState, context: MmEffectContext, stack_object_id: int) -> MmPendingDecision:
	var first_id: int = _next_chooser_id(state, context, -1)
	if first_id == MmGameState.NO_PLAYER:
		return null
	return _keep_decision(state, context, first_id, stack_object_id, [] as Array[int])


## The next player in turn order with a choice to make, once the first has chosen.
func decision_once_answered(state: MmGameState, context: MmEffectContext, answer: Variant,
		stack_object_id: int) -> MmPendingDecision:
	var order: Array[int] = _turn_order(state)
	var next_id: int = _next_chooser_id(state, context, order.find(_next_chooser_id(state, context, -1)))
	if next_id == MmGameState.NO_PLAYER:
		return null
	return _keep_decision(state, context, next_id, stack_object_id, MmPendingDecision.ids_of(answer))


## Nothing, since no player had a choice: each keeps their one, or has none.
func numbers(_state: MmGameState, _context: MmEffectContext) -> Array[int]:
	return [] as Array[int]


## The object IDs of the permanents sacrificed, once one player has chosen what to keep.
func numbers_with_answer(state: MmGameState, context: MmEffectContext, answer: Variant) -> Array[int]:
	return _the_rest(state, context, MmPendingDecision.ids_of(answer))


## The object IDs of the permanents sacrificed, once both players have chosen what to keep.
func numbers_with_answers(state: MmGameState, context: MmEffectContext, answer: Variant, later_answer: Variant) -> Array[int]:
	var kept: Array[int] = MmPendingDecision.ids_of(answer)
	kept.append_array(MmPendingDecision.ids_of(later_answer))
	return _the_rest(state, context, kept)


func next_batch(state: MmGameState, _context: MmEffectContext, step: int, numbers: Array[int]) -> Array[MmEvent]:
	var batch: Array[MmEvent] = []
	if step != 0:
		return batch
	for id: int in numbers:
		var permanent: MmGameObject = state.object(id)
		if permanent == null or permanent.zone() != state.battlefield:
			continue
		batch.append(ZoneChangeEvent.new(permanent, state.player(permanent.owner_id).graveyard, MmZone.BOTTOM,
			ZoneChangeEvent.Reason.SACRIFICE))
	return batch


## The players in turn order from the active player (CR 101.4).
func _turn_order(state: MmGameState) -> Array[int]:
	return [state.active_player_id, state.opponent_of(state.active_player_id).id] as Array[int]


## The first player after index [param after] in turn order who controls more than one
## match, so has a choice to make, or MmGameState.NO_PLAYER.
func _next_chooser_id(state: MmGameState, context: MmEffectContext, after: int) -> int:
	var order: Array[int] = _turn_order(state)
	for index: int in range(after + 1, order.size()):
		if _candidates(state, context, order[index]).size() > 1:
			return order[index]
	return MmGameState.NO_PLAYER


## [param player_id]'s choice, made knowing [param kept], what the players before them kept
## (CR 101.4b).
func _keep_decision(state: MmGameState, context: MmEffectContext, player_id: int,
		stack_object_id: int, kept: Array[int]) -> ChoosePermanentsDecision:
	var decision: ChoosePermanentsDecision = ChoosePermanentsDecision.new(player_id, stack_object_id, 1,
		_candidates(state, context, player_id), filter)
	decision.purpose = ChoosePermanentsDecision.Purpose.KEEP
	decision.is_for_effect = true
	# Game ADR 0127: the rest beside what each player before them kept, so they see it. A
	# player with one match keeps it, so nothing of theirs is bound.
	var order: Array[int] = _turn_order(state)
	for before_id: int in order.slice(0, order.find(player_id)):
		var theirs: Array[int] = _candidates(state, context, before_id)
		if theirs.size() <= 1:
			continue
		for id: int in theirs:
			if not kept.has(id):
				decision.bound_ids.append(id)
	decision.bound_ids.sort()
	return decision


## Every match of each player with a choice that is not in [param kept], in ID order. A
## player with one match keeps it.
func _the_rest(state: MmGameState, context: MmEffectContext, kept: Array[int]) -> Array[int]:
	var rest: Array[int] = []
	for player_id: int in _turn_order(state):
		var candidates: Array[int] = _candidates(state, context, player_id)
		if candidates.size() <= 1:
			continue
		for id: int in candidates:
			if not kept.has(id):
				rest.append(id)
	rest.sort()
	return rest


## The permanents [param player_id] controls that match [member filter], in ID order.
func _candidates(state: MmGameState, context: MmEffectContext, player_id: int) -> Array[int]:
	return MmFilter.permanent_ids(state, filter, context, player_id)
