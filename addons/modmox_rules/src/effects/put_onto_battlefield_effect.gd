class_name PutOntoBattlefieldEffect
extends MmEffect
## "Put a [filter] card from your hand onto the battlefield" (CR 305.4), as Murasa Rootgrazer
## says inside its "you may" (MayEffect): its controller chooses one card of their hand that
## matches [member filter] as the effect begins, and it enters the battlefield untapped under
## their control (CR 110.2). A land put so is not played: no land drop is used, and none is
## needed (engine ADR 0057's sixth addendum). With no such card in the hand, nothing is asked
## and nothing happens.
# Later: "put ... tapped", several cards, or another player's hand, once a card says so.

## Which cards of the hand may be put, as "a basic land card". Null matches any card.
@export var filter: MmFilter = null


func decision_as_it_begins(state: MmGameState, context: MmEffectContext, stack_object_id: int) -> MmPendingDecision:
	var cards: Array[MmReference] = _candidates(state, context)
	if cards.is_empty():
		return null
	var decision: ChooseObjectDecision = ChooseObjectDecision.new(context.controller_id, stack_object_id,
		ChooseObjectDecision.NO_CHOICE_INDEX, filter, cards)
	decision.purpose = ChooseObjectDecision.Purpose.PUT_ONTO_BATTLEFIELD
	return decision


## Nothing to put: no card of the hand matches.
func numbers(_state: MmGameState, _context: MmEffectContext) -> Array[int]:
	return [] as Array[int]


## The object ID of the card chosen, among the same candidates the decision listed.
func numbers_with_answer(state: MmGameState, context: MmEffectContext, answer: Variant) -> Array[int]:
	var cards: Array[MmReference] = _candidates(state, context)
	var index: int = answer as int
	if index < 0 or index >= cards.size():
		return [] as Array[int]
	return [cards[index].id] as Array[int]


func next_batch(state: MmGameState, context: MmEffectContext, step: int, worked_out: Array[int]) -> Array[MmEvent]:
	var batch: Array[MmEvent] = []
	if step != 0:
		return batch
	var hand: MmZone = state.player(context.controller_id).hand
	for id: int in worked_out:
		var card: MmGameObject = state.object(id)
		if card == null or card.zone() != hand:
			continue  # It left the hand since it was chosen.
		batch.append(ZoneChangeEvent.new(card, state.battlefield, MmZone.BOTTOM, ZoneChangeEvent.Reason.PUT_ONTO_BATTLEFIELD))
	return batch


## The cards of the controller's hand that match, in ID order.
func _candidates(state: MmGameState, context: MmEffectContext) -> Array[MmReference]:
	var found: Array[MmReference] = []
	var ids: Array[int] = []
	for card: MmGameObject in state.player(context.controller_id).hand.objects():
		var reference: MmReference = MmReference.to_object(card.id)
		if filter == null or filter.matches(state, reference, context):
			ids.append(card.id)
	ids.sort()
	for id: int in ids:
		found.append(MmReference.to_object(id))
	return found
