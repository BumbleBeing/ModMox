class_name SacrificeEffect
extends MmEffect
## "[players] sacrifice(s) [count] [filter]" (CR 701.21a), as Agent of the Fates's "each
## opponent sacrifices a creature of their choice" or Accursed Marauder's "each player
## sacrifices a nontoken creature of their choice": each player chooses that many of the
## permanents they control that match [member filter], and they move to their owners'
## graveyards all at once. A player is asked the ChoosePermanentsDecision that
## SacrificePermanentsCost asks, marked as an effect's, but only when there is a choice:
## controlling that many or fewer, they sacrifice every one, and with none nothing happens.
## When several players sacrifice, in turn order from the active player (CR 101.4) each
## player with a choice chooses, knowing what was chosen before them (CR 101.4b): the first
## as the effect begins, the second once that is answered, as SacrificeTheRestEffect asks
## (engine ADR 0088's addendum "each player sacrificing"); each choice carries what was
## chosen before it and what a player with no choice loses, as the decision's bound_ids (game
## ADR 0127). Then everything chosen, and every match of a player with no choice, is
## sacrificed in one batch. It is not destruction, so
## indestructible and regeneration never stop it. A player can sacrifice only a permanent they
## control, so the filter is authored without "you control".
# Later: a third player's choice, once a game has more than two players (ADR 0001).

## The players who sacrifice: each opponent, you, a target player or each player.
@export var players: MmSelection
@export var count: int = 1
@export var filter: MmFilter


## The first player in turn order with a choice to make, asked which to sacrifice.
func decision_as_it_begins(state: MmGameState, context: MmEffectContext, stack_object_id: int) -> MmPendingDecision:
	var first_id: int = _next_chooser_id(state, context, -1)
	if first_id == MmGameState.NO_PLAYER:
		return null  # Nothing to choose: all of them go, or none.
	return _sacrifice_decision(state, context, first_id, stack_object_id, [] as Array[int])


## The next player in turn order with a choice to make, once the first has chosen.
func decision_once_answered(state: MmGameState, context: MmEffectContext, answer: Variant,
		stack_object_id: int) -> MmPendingDecision:
	var order: Array[int] = _sacrificer_ids(state, context)
	var next_id: int = _next_chooser_id(state, context, order.find(_next_chooser_id(state, context, -1)))
	if next_id == MmGameState.NO_PLAYER:
		return null
	return _sacrifice_decision(state, context, next_id, stack_object_id, MmPendingDecision.ids_of(answer))


## The object IDs of the permanents sacrificed, with no choice to make: every match of each
## player, or none.
func numbers(state: MmGameState, context: MmEffectContext) -> Array[int]:
	return _sacrificed_with(state, context, [] as Array[int])


## The object IDs of the permanents sacrificed, once one player has chosen.
func numbers_with_answer(state: MmGameState, context: MmEffectContext, answer: Variant) -> Array[int]:
	return _sacrificed_with(state, context, MmPendingDecision.ids_of(answer))


## The object IDs of the permanents sacrificed, once two players have chosen.
func numbers_with_answers(state: MmGameState, context: MmEffectContext, answer: Variant, later_answer: Variant) -> Array[int]:
	var chosen: Array[int] = MmPendingDecision.ids_of(answer)
	chosen.append_array(MmPendingDecision.ids_of(later_answer))
	return _sacrificed_with(state, context, chosen)


func next_batch(state: MmGameState, context: MmEffectContext, step: int, numbers: Array[int]) -> Array[MmEvent]:
	var batch: Array[MmEvent] = []
	if step != 0:
		return batch
	var sacrificer_ids: Array[int] = _sacrificer_ids(state, context)
	for id: int in numbers:
		var permanent: MmGameObject = state.object(id)
		if permanent == null or permanent.zone() != state.battlefield or not sacrificer_ids.has(permanent.controller_id):
			continue  # CR 701.21a: only a permanent its player controls.
		batch.append(ZoneChangeEvent.new(permanent, state.player(permanent.owner_id).graveyard, MmZone.BOTTOM,
			ZoneChangeEvent.Reason.SACRIFICE))
	return batch


func selections() -> Array[MmSelection]:
	return [players]


## The players [member players] finds, in turn order from the active player (CR 101.4).
func _sacrificer_ids(state: MmGameState, context: MmEffectContext) -> Array[int]:
	var found: Array[int] = []
	for selected: MmReference in players.select(state, context):
		if selected.is_player():
			found.append(selected.id)
	var order: Array[int] = []
	for player_id: int in [state.active_player_id, state.opponent_of(state.active_player_id).id]:
		if found.has(player_id):
			order.append(player_id)
	return order


## The first player after index [param after] in [method _sacrificer_ids] who controls more
## matches than [member count], so has a choice to make, or MmGameState.NO_PLAYER.
func _next_chooser_id(state: MmGameState, context: MmEffectContext, after: int) -> int:
	if count <= 0:
		return MmGameState.NO_PLAYER
	var order: Array[int] = _sacrificer_ids(state, context)
	for index: int in range(after + 1, order.size()):
		if _candidates(state, context, order[index]).size() > count:
			return order[index]
	return MmGameState.NO_PLAYER


## [param player_id]'s choice, made knowing [param chosen], what the players before them
## chose (CR 101.4b).
func _sacrifice_decision(state: MmGameState, context: MmEffectContext, player_id: int,
		stack_object_id: int, chosen: Array[int]) -> ChoosePermanentsDecision:
	var decision: ChoosePermanentsDecision = ChoosePermanentsDecision.new(player_id, stack_object_id, count,
		_candidates(state, context, player_id), filter)
	decision.purpose = ChoosePermanentsDecision.Purpose.SACRIFICE
	decision.is_for_effect = true
	# Game ADR 0127: what was chosen before, and what no one chooses, so the player sees it.
	decision.bound_ids = _sacrificed_with(state, context, chosen)
	return decision


## [param chosen], with every match of each player who had no choice to make, in ID order.
func _sacrificed_with(state: MmGameState, context: MmEffectContext, chosen: Array[int]) -> Array[int]:
	if count <= 0:
		return [] as Array[int]
	var sacrificed: Array[int] = chosen.duplicate()
	for player_id: int in _sacrificer_ids(state, context):
		var candidates: Array[int] = _candidates(state, context, player_id)
		if candidates.size() <= count:
			sacrificed.append_array(candidates)
	sacrificed.sort()
	return sacrificed


## The permanents [param player_id] controls that match [member filter], in ID order.
func _candidates(state: MmGameState, context: MmEffectContext, player_id: int) -> Array[int]:
	return MmFilter.permanent_ids(state, filter, context, player_id)
