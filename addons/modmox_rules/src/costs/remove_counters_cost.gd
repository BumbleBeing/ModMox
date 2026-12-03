class_name RemoveCountersCost
extends MmCost
## "Remove [amount] [kind] counters from this permanent" (CR 118.3, 122.8), as Guiding Hydra's
## "you may remove a +1/+1 counter from this creature". Payable only while the source is on
## the battlefield under the payer's control with at least that many.
##
## With a [member filter], "from [filter]" instead, as Bolrac-Clan Crusher's "Remove a +1/+1
## counter from a creature you control" (engine ADR 0076's addendum): the payer chooses one
## permanent that matches and has at least that many, as a sacrifice cost is chosen, through a
## ChoosePermanentsDecision whose purpose is REMOVE_COUNTERS. The filter says whose it is.

@export var kind: MmCounter.Kind = MmCounter.Kind.PLUS_ONE_PLUS_ONE
@export var amount: int = 1
## Null for "from this permanent".
@export var filter: MmFilter = null


func can_pay(state: MmGameState, source: MmGameObject, payer_id: int) -> bool:
	if filter != null:
		return not candidates(state, source, payer_id).is_empty()
	return source != null and source.zone() == state.battlefield and source.controller_id == payer_id \
		and source.counters_of(kind) >= amount


## Asks which permanent loses the counters, when [member filter] says which may. Its stack
## object is the source's ID here, as a sacrifice cost's is.
func choice(state: MmGameState, source: MmGameObject, payer_id: int) -> MmPendingDecision:
	if filter == null:
		return null
	var decision: ChoosePermanentsDecision = ChoosePermanentsDecision.new(payer_id, 0 if source == null else source.id,
		1, candidates(state, source, payer_id), filter)
	decision.purpose = ChoosePermanentsDecision.Purpose.REMOVE_COUNTERS
	decision.counter_kind = kind
	decision.counters_removed = amount
	return decision


func pay(state: MmGameState, source: MmGameObject, _payer_id: int, chosen: Array[int]) -> void:
	if filter == null:
		state.perform(CountersRemovedEvent.new(source.id, kind, amount))
		return
	assert(chosen.size() == 1, "Remove counters from exactly one permanent, not %d." % chosen.size())
	state.perform(CountersRemovedEvent.new(chosen[0], kind, amount))


## The permanents matching [member filter] with at least [member amount] [member kind]
## counters, in ID order.
func candidates(state: MmGameState, source: MmGameObject, payer_id: int) -> Array[int]:
	var context: MmEffectContext = MmEffectContext.new(payer_id, 0 if source == null else source.id)
	return MmFilter.permanent_ids(state, filter, context, MmFilter.ANY_CONTROLLER).filter(func(id: int) -> bool:
		return state.object(id).counters_of(kind) >= amount)
