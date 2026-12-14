class_name PutFromHandOnBottomCost
extends MmCost
## "Put a card from your hand on the bottom of your library" as a cost (CR 118), as Fire
## Prophecy's "You may put a card from your hand on the bottom of your library. If you do, draw
## a card.": the payer chooses one card of their own hand as it is paid, and it goes under
## every card of its owner's library, a new object there (ADR 0008) that its owner knows and
## the other player does not. Payable only while their hand holds a card, so "if you do" never
## happens with an empty hand (CR 118.3). The choice is a ChooseObjectDecision whose purpose is
## PUT_ON_BOTTOM, among the cards of the hand in ID order, asked only when there is a choice: a
## hand of one card goes to the bottom unasked, as a DiscardCardsCost discards a hand of just
## that many. It needs nothing of its source, so it can be paid after the source has left
## (engine ADR 0088's tenth addendum).
# Later: several cards, a kind of card, "on top", and as the cost of a cast or an activation,
# each once a card says so.


func can_pay(state: MmGameState, _source: MmGameObject, payer_id: int) -> bool:
	return not state.player(payer_id).hand.is_empty()


## Asks which card of the hand, or null when the hand holds just one. Its stack object is the
## source's ID here; a resolution asking it names the ability resolving instead.
func choice(state: MmGameState, source: MmGameObject, payer_id: int) -> MmPendingDecision:
	var cards: Array[MmReference] = candidates(state, payer_id)
	if cards.size() <= 1:
		return null
	var decision: ChooseObjectDecision = ChooseObjectDecision.new(payer_id, 0 if source == null else source.id,
		ChooseObjectDecision.NO_CHOICE_INDEX, null, cards)
	decision.purpose = ChooseObjectDecision.Purpose.PUT_ON_BOTTOM
	return decision


## Puts the chosen card on the bottom of its owner's library, or the hand's one card when
## nothing was chosen.
func pay(state: MmGameState, _source: MmGameObject, payer_id: int, chosen: Array[int]) -> void:
	var card: MmGameObject = state.object(chosen[0]) if not chosen.is_empty() \
		else state.object(candidates(state, payer_id)[0].id)
	state.perform(ZoneChangeEvent.new(card, state.player(card.owner_id).library, MmZone.BOTTOM,
		ZoneChangeEvent.Reason.PUT_ON_BOTTOM))


## The cards of the payer's hand, in ID order.
func candidates(state: MmGameState, payer_id: int) -> Array[MmReference]:
	var found: Array[MmReference] = []
	for card: MmGameObject in MmGameObject.sort_by_id(state.player(payer_id).hand.objects()):
		found.append(MmReference.to_object(card.id))
	return found
